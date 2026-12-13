const test = require('node:test');
const assert = require('node:assert/strict');
const {initial, open, reconcile} = require('./sync.js');
const resources = [['PF',28,36],['Slot',3,4]];
function memory(){
  const data = new Map();
  return {getItem:key=>data.get(key)??null,setItem:(key,v)=>data.set(key,v)};
}
test('campi distinti e sincronizzazione ripetuta',()=>{
  const state=initial(resources);
  state.values=[[26,3],[28,1]];
  const {next}=reconcile(state,resources);
  assert.deepEqual(next.values,[[26,1],[26,1]]);
  assert.deepEqual(reconcile(next,resources).next,next);
});
test('due eventi sullo stesso campo richiedono una scelta anche a parità di valore',()=>{
  const state=initial(resources);
  state.values=[[26,3],[26,3]];
  assert.equal(reconcile(state,resources).next,null);
  assert.deepEqual(reconcile(state,resources,{0:'combina'}).next.base,[24,3]);
  assert.deepEqual(reconcile(state,resources,{0:'telefono'}).next.base,[26,3]);
});
test('nessun taglio silenzioso e nessun aggiornamento parziale',()=>{
  const state=initial(resources);
  state.values=[[34,0],[35,1]];
  const result=reconcile(state,resources,{0:'combina',1:'combina'});
  assert.equal(result.next,null);
  assert.equal(result.conflicts.length,2);
  assert.deepEqual(reconcile(state,resources,{0:'picco',1:'telefono'}).next.base,[34,1]);
});
test('interruzione prima e dopo la scrittura, recupero e ripristino',()=>{
  const storage=memory(), restart=()=>open(storage,'test',resources);
  const local=restart(), state=initial(resources);
  state.values[0][0]=15;
  local.commit(state,'PF');
  const next=reconcile(state,resources).next;
  const write=storage.setItem;
  storage.setItem=()=>{throw Error('spazio esaurito')};
  assert.throws(()=>local.commit(next,'sync'));
  assert.deepEqual(restart().read().current,state);
  storage.setItem=write;
  restart().commit(next,'sync');
  const saved=restart().read();
  assert.deepEqual(reconcile(saved.current,resources).next,next);
  assert.deepEqual(saved.past[0].state,state);
});
test('rifiuta copie obsolete o corrotte',()=>{
  const storage=memory(), a=open(storage,'test',resources), b=open(storage,'test',resources);
  a.commit(initial(resources),'init');
  assert.throws(()=>b.commit(initial(resources),'init'));
  storage.setItem('picco-demo-v3-test','{');
  assert.throws(()=>open(storage,'test',resources));
  assert.equal(storage.getItem('picco-demo-v3-test'),'{');
});
test('recupera le variazioni pendenti della prima demo',()=>{
  const storage=memory();
  storage.setItem('picco-demo-v2-test',JSON.stringify({page:0,values:[[26,3],[28,2]],
    pending:[{device:0,i:0,delta:-2},{device:1,i:1,delta:-1}]}));
  const state=open(storage,'test',resources).read().current;
  assert.deepEqual(state.base,[28,3]);
  assert.deepEqual(reconcile(state,resources).next.base,[26,2]);
});
