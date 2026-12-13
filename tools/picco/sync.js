// Modello locale del simulatore. Ogni salvataggio contiene entrambe le copie
// e l'ultima base comune. Non usa l'ora di sistema né riapplica incrementi.
const PiccoSync = (() => {
  function initial(resources) {
    const base = resources.map(r => r[1]);
    return {base, values: [[...base], [...base]], page: 0};
  }

  function limits(state,resources){
    const fields=state.local?.fields??{};
    return resources.map((r,i)=>fields[['HPMax',null,'SlotsTotal 19','SlotsTotal 20'][i]]??r[2]);
  }

  function validate(state, resources) {
    const max=limits(state,resources);
    if(max.some(n=>n!=null&&(!Number.isSafeInteger(n)||n<0)))throw Error('Massimo non valido');
    const valid = row => Array.isArray(row) && row.length === resources.length &&
      row.every((n,i) => Number.isSafeInteger(n) && n >= 0 &&
        n <= (max[i] ?? Infinity));
    if (!Array.isArray(state?.values) || state.values.length !== 2 ||
        !state.values.every(valid) || !valid(state.base) ||
        !Number.isInteger(state.page) || !resources[state.page]) {
      throw Error('Copia non valida');
    }
    return state;
  }

  function migrate(old, resources) {
    const state = initial(resources);
    state.page = old.page;
    state.values = old.values;
    state.base = [...old.values[0]];
    const phone = [...old.values[1]];
    for (const {device,i,delta} of old.pending) {
      if (![0,1].includes(device) || !Number.isInteger(i) || !resources[i] ||
          !Number.isSafeInteger(delta)) throw Error('Registro non valido');
      (device ? phone : state.base)[i] -= delta;
    }
    if (!phone.every((n,i) => state.base[i] === n)) throw Error('Base incerta');
    return validate(state, resources);
  }

  function reconcile(state, resources, choices = {}) {
    validate(state, resources);
    const max=limits(state,resources);
    const next = structuredClone(state);
    const conflicts = [];
    state.base.forEach((base,i) => {
      const [a,b] = state.values.map(row => row[i]);
      let value = a === base ? b : a;
      if (a !== base && b !== base) {
        const sum = a + b - base;
        const options = {picco:a, telefono:b};
        if (Number.isSafeInteger(sum) && sum >= 0 && sum <= (max[i] ?? Infinity)) {
          options.combina = sum;
        }
        if (!Object.hasOwn(options, choices[i])) {
          conflicts.push({i, base, options});
          return;
        }
        value = options[choices[i]];
      }
      next.base[i] = next.values[0][i] = next.values[1][i] = value;
    });
    return {next:conflicts.length ? null : next, conflicts};
  }

  // Una singola scrittura sostituisce dati e cronologia insieme.
  function open(storage, name, resources) {
    const key = 'picco-demo-v3-' + name;
    let raw = storage.getItem(key);
    let data;
    if (raw === null) {
      const old = storage.getItem('picco-demo-v2-' + name);
      data = {current: old === null ? initial(resources) : migrate(JSON.parse(old), resources), past:[]};
    } else {
      data = JSON.parse(raw);
      validate(data.current, resources);
      if (!Array.isArray(data.past)) throw Error('Cronologia non valida');
      for (const entry of data.past) validate(entry.state, resources);
    }
    function commit(state, label) {
      validate(state, resources);
      if (storage.getItem(key) !== raw) throw Error('Versione cambiata');
      const past = label ? [{state:data.current, label}, ...data.past].slice(0,30) : data.past;
      const next = {current:structuredClone(state), past};
      const encoded = JSON.stringify(next);
      storage.setItem(key, encoded);
      raw = encoded;
      data = next;
    }
    return {commit, read:()=>structuredClone(data)};
  }
  return {initial, reconcile, open, limits};
})();
if (typeof module !== 'undefined') module.exports = PiccoSync;
