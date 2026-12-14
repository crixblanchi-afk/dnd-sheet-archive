package com.example.dnd_sheet_archive;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.pm.PackageManager;
import android.os.*;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodChannel;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.Collections;
import java.util.List;
import java.util.UUID;

// One GATT operation at a time. All state, including timeout handling, lives on the main looper.
@SuppressWarnings("deprecation")
final class PiccoBle extends BluetoothGattCallback {
    static final int PERMISSION = 4394;
    private static final UUID SERVICE = UUID.fromString("ca974ef0-1fa0-45ae-905e-3c01884cc502");
    private static final UUID PIPE = UUID.fromString("ca974ef1-1fa0-45ae-905e-3c01884cc502");
    private final Activity activity;
    private final MethodChannel channel;
    private final Handler main = new Handler(Looper.getMainLooper());
    private BluetoothLeScanner scanner;
    private ScanCallback scan;
    private BluetoothGatt link;
    private BluetoothGattCharacteristic pipe;
    private String address;
    private AlertDialog confirmation;
    private boolean running;
    private boolean highPriority;
    private int idlePolls;
    private int packet, nonce, offset, code;
    private byte[] request, reply;
    private final Runnable timeout = () -> fail("Tempo scaduto");

    PiccoBle(Activity activity, BinaryMessenger messenger) {
        this.activity = activity;
        channel = new MethodChannel(messenger, "dnd_archive/picco_ble");
        channel.setMethodCallHandler((call, result) -> {
            stop();
            if (call.method.equals("start")) {
                running = true;
                address = (String) call.arguments;
                if (!allowed()) activity.requestPermissions(permissions(), PERMISSION);
                else begin();
            } else if (!call.method.equals("stop")) {
                result.notImplemented();
                return;
            }
            result.success(null);
        });
    }

    private String[] permissions() {
        return Build.VERSION.SDK_INT >= 31 ?
            new String[]{Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT} :
            new String[]{Manifest.permission.ACCESS_FINE_LOCATION};
    }

    private boolean allowed() {
        for (String p : permissions())
            if (activity.checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED) return false;
        return true;
    }

    void resumePermission() {
        if (!running || link != null || scan != null) return;
        if (allowed()) begin();
        else status("Autorizza il Bluetooth e riprova.");
    }

    void dispose() {
        stop();
        channel.setMethodCallHandler(null);
    }

    private void status(String text) { channel.invokeMethod("status", text); }

    private void stopScan() {
        ScanCallback old = scan;
        scan = null;
        if (old != null) try { scanner.stopScan(old); } catch (RuntimeException ignored) {}
    }

    private void stop() {
        running = false;
        if (confirmation != null) {
            confirmation.dismiss();
            confirmation = null;
        }
        main.removeCallbacksAndMessages(null);
        stopScan();
        BluetoothGatt old = link;
        link = null;
        if (old != null) try { old.close(); } catch (RuntimeException ignored) {}
        request = reply = null;
        offset = 0;
        idlePolls = 0;
        highPriority = false;
        packet = 20;
        pipe = null;
    }

    private void fail(String message) {
        stop();
        if (address != null && allowed()) {
            running = true;
            status(message + " · Riprovo tra 8 secondi");
            main.postDelayed(this::begin, 8000);
        } else status(message + " · Tocca Riconnetti");
    }

    private void deadline(long ms) {
        main.removeCallbacks(timeout);
        main.postDelayed(timeout, ms);
    }

    private void begin() {
        try {
            BluetoothManager manager = activity.getSystemService(BluetoothManager.class);
            BluetoothAdapter adapter = manager == null ? null : manager.getAdapter();
            if (adapter == null || !adapter.isEnabled()) { fail("Attiva Bluetooth"); return; }
            if (address != null) {
                BluetoothDevice known = adapter.getRemoteDevice(address);
                if (known.getBondState() != BluetoothDevice.BOND_BONDED) {
                    status("Associazione rimossa. Disattiva la sincronizzazione e ripeti l’associazione.");
                    return;
                }
                connect(known);
                return;
            }
            scanner = adapter.getBluetoothLeScanner();
            status("Cerco il Picco…");
            scan = new ScanCallback() {
                @Override public void onScanResult(int type, ScanResult result) {
                    main.post(() -> {
                        if (scan != this) return;
                        stopScan();
                        connect(result.getDevice());
                    });
                }
                @Override public void onScanFailed(int error) {
                    main.post(() -> { if (scan == this) fail("Scansione non riuscita"); });
                }
            };
            scanner.startScan(Collections.singletonList(new ScanFilter.Builder()
                .setServiceUuid(new ParcelUuid(SERVICE)).build()), new ScanSettings.Builder()
                .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), scan);
            deadline(25000);
        } catch (RuntimeException e) { fail("Bluetooth non disponibile"); }
    }

    private void connect(BluetoothDevice device) {
        try {
            status("Connessione al Picco…");
            link = device.connectGatt(activity, false, this, BluetoothDevice.TRANSPORT_LE);
            if (link == null) fail("Picco non disponibile");
            else deadline(35000);
        } catch (RuntimeException e) { fail("Connessione non riuscita"); }
    }

    private void run(BluetoothGatt g, Runnable action) {
        main.post(() -> {
            if (link != g) return;
            try { action.run(); } catch (RuntimeException e) { fail("Scambio interrotto"); }
        });
    }

    @Override public void onConnectionStateChange(BluetoothGatt g, int result, int state) {
        run(g, () -> {
            if (result != 0 || state != BluetoothProfile.STATE_CONNECTED) { fail("Picco offline"); return; }
            deadline(90000);
            if (g.getDevice().getBondState() == BluetoothDevice.BOND_NONE) g.getDevice().createBond();
            waitForBond(g);
        });
    }

    private void waitForBond(BluetoothGatt g) {
        if (g.getDevice().getBondState() != BluetoothDevice.BOND_BONDED) {
            main.postDelayed(() -> run(g, () -> waitForBond(g)), 500);
            return;
        }
        deadline(15000);
        if (!g.requestMtu(247) && !g.discoverServices()) fail("Servizio non disponibile");
    }

    @Override public void onMtuChanged(BluetoothGatt g, int mtu, int result) {
        run(g, () -> {
            if (result == 0) packet = Math.max(20, Math.min(mtu - 3, 240));
            if (pipe == null && !g.discoverServices()) fail("Servizio non disponibile");
        });
    }

    private void setPriority(BluetoothGatt g, boolean high) {
        if (high == highPriority) return;
        highPriority = high;
        g.requestConnectionPriority(high
            ? BluetoothGatt.CONNECTION_PRIORITY_HIGH
            : BluetoothGatt.CONNECTION_PRIORITY_LOW_POWER);
    }

    @Override public void onServicesDiscovered(BluetoothGatt g, int result) {
        run(g, () -> {
            BluetoothGattService service = g.getService(SERVICE);
            pipe = service == null ? null : service.getCharacteristic(PIPE);
            if (result != 0 || pipe == null) { fail("Firmware incompatibile"); return; }
            idlePolls = 0;
            setPriority(g, true);
            poll();
        });
    }

    private void poll() {
        deadline(15000);
        if (!link.readCharacteristic(pipe)) fail("Lettura interrotta");
    }

    @Override public void onCharacteristicRead(BluetoothGatt g, BluetoothGattCharacteristic c, int result) {
        byte[] bytes = c.getValue();
        run(g, () -> {
            if (result != 0 || bytes == null) { fail("Lettura non autorizzata"); return; }
            if (bytes.length == 1 && bytes[0] == 0 && request == null) {
                idlePolls++;
                if (idlePolls >= 3) setPriority(g, false);
                long delayMs = idlePolls < 3 ? 1000 : idlePolls < 8 ? 2000 : 3000;
                main.postDelayed(() -> run(g, this::poll), delayMs);
                return;
            }
            idlePolls = 0;
            ByteBuffer frame = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
            int id = frame.getInt(), length = frame.getInt(), pos = frame.getInt();
            if (frame.getShort() != 0 || length < 1 || length > 24576 || pos != offset ||
                !frame.hasRemaining() || frame.remaining() > length - offset) {
                fail("Pacchetto non valido"); return;
            }
            if (request == null) { nonce = id; request = new byte[length]; }
            if (nonce != id || request.length != length) { fail("Scambio cambiato"); return; }
            int size = frame.remaining();
            frame.get(request, offset, size);
            offset += size;
            if (offset < length) { setPriority(g, true); poll(); return; }
            deadline(45000);
            if (address == null) {
                long check = 100000 + (nonce & 0xffffffffL) % 900000;
                confirmation = new AlertDialog.Builder(activity)
                    .setTitle("Associa questo Picco?")
                    .setMessage("Verifica che il lettore mostri Bluetooth #" + check +
                        ". Se serve, tocca Sync Bluetooth sul Picco per vedere il codice.")
                    .setNegativeButton("Annulla", (dialog, button) -> fail("Associazione annullata"))
                    .setOnCancelListener(dialog -> fail("Associazione annullata"))
                    .setPositiveButton("Il codice coincide", (dialog, button) -> run(g, () -> {
                        String mac = g.getDevice().getAddress();
                        channel.invokeMethod("paired", mac, new Callback(g) {
                            @Override void accept(Object ok) {
                                if (!Boolean.TRUE.equals(ok)) { fail("Associazione non salvata"); return; }
                                address = mac;
                                exchange(g);
                            }
                        });
                    })).show();
            } else exchange(g);
        });
    }

    private abstract class Callback implements MethodChannel.Result {
        final BluetoothGatt g;
        Callback(BluetoothGatt g) { this.g = g; }
        abstract void accept(Object value);
        public void success(Object value) { run(g, () -> accept(value)); }
        public void error(String msg, String detail, Object extra) { run(g, () -> fail("Archivio non disponibile")); }
        public void notImplemented() { error(null, null, null); }
    }

    private void exchange(BluetoothGatt g) {
        status("Picco collegato · Scambio in corso");
        channel.invokeMethod("exchange", request, new Callback(g) {
            @Override void accept(Object value) {
                List<?> response = (List<?>) value;
                code = (Integer) response.get(0);
                reply = (byte[]) response.get(1);
                if (reply.length == 0 || reply.length > 98304) { fail("Risposta non valida"); return; }
                offset = 0;
                if (reply.length > packet - 14) setPriority(g, true);
                write();
            }
        });
    }

    private void write() {
        int n = Math.min(packet - 14, reply.length - offset);
        byte[] frame = ByteBuffer.allocate(14 + n).order(ByteOrder.LITTLE_ENDIAN)
            .putInt(nonce).putInt(reply.length).putInt(offset).putShort((short)code)
            .put(reply, offset, n).array();
        offset += n;
        pipe.setWriteType(BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT);
        pipe.setValue(frame);
        deadline(15000);
        if (!link.writeCharacteristic(pipe)) fail("Invio interrotto");
    }

    @Override public void onCharacteristicWrite(BluetoothGatt g, BluetoothGattCharacteristic c, int result) {
        run(g, () -> {
            if (result != 0) { fail("Scrittura interrotta"); return; }
            if (offset < reply.length) { write(); return; }
            request = reply = null;
            offset = 0;
            status(code == 200 || code == 304 ? "Picco collegato" :
                code == 503 ? "Scambio in pausa" : "Controlla il Picco (" + code + ")");
            poll();
        });
    }
}
