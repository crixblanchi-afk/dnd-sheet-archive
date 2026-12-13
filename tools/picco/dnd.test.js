const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

function view() {
  const sources = ['dnd-schema.js','dnd.js'].map(file=>fs.readFileSync(__dirname+'/'+file,'utf8'));
  const root = {querySelector:()=>({querySelectorAll:()=>[],isConnected:true})};
  const api = vm.runInNewContext(sources.join('\n')+'\ncreateDndView(root,dndSchema)', {root,structuredClone});
  api.render({values:[28,0,3,2],readOnly:false,status:'Locale'});
  return {api,root};
}

test('D&D covers the three PDF pages and both pictures',()=>{
  const {api}=view();
  const names=require('../../assets/sheet/fields.json').map(f=>f.name);
  assert.deepEqual(new Set(api.keys()),new Set([...names,'CharacterAppearanceImage','FactionSymbolImage']));
});

test('preview keeps notes as text and separates prepared spells from spent slots',()=>{
  const {api,root}=view();
  api.select({name:'<img>',fields:{'Spells 1015':'Scudo','Check Box 251':true,
    'SlotsTotal 19':'4','SlotsRemaining 19':'1'},comments:{'Spells 1015':'<script>test</script>'}});
  assert.doesNotMatch(root.innerHTML,/<img|data-delta/);
  api.action({go:'11'});
  assert.match(root.innerHTML,/●<.*>Scudo</);
  assert.match(root.innerHTML,/Rimasti<\/small>3/);
  assert.doesNotMatch(root.innerHTML,/data-delta/);
  api.action({go:'9'});
  assert.match(root.innerHTML,/Livello 1 · Scudo/);
  assert.match(root.innerHTML,/&lt;script&gt;/);
  api.select();
  assert.match(root.innerHTML,/>28<\/b>/);
});

test('horizontal navigation and index return to the same sheet',()=>{
  const {api,root}=view();
  api.step(1);
  assert.match(root.innerHTML,/skillBox/);
  api.action({menu:''});
  assert.match(root.innerHTML,/toc/);
  api.action({menu:''});
  assert.match(root.innerHTML,/skillBox/);
  api.step(-1);
  assert.match(root.innerHTML,/HPCurrent/);
  assert.doesNotMatch(root.innerHTML,/data-delta|footer|<h2/);
});

test('editing a proficiency preserves unrelated clocks and the original JSON',()=>{
  const {api}=view();
  const stamp='2025-01-01T00:00:00Z';
  const c={name:'Lys',fields:{},updatedAt:stamp,clocks:{name:stamp}};
  let copy;
  api.render({values:[28,0,3,2],previewChanged:v=>copy=v});
  api.select(c);
  api.action({field:'Check Box 23',kind:'skill'});
  assert.equal(copy.fields['Check Box 23'],true);
  assert.equal(copy.clocks['field:Check Box 23'],copy.updatedAt);
  assert.equal(copy.clocks.name,stamp);
  assert.equal(copy.clockFloor,stamp);
  assert.deepEqual(c.fields,{});
});
