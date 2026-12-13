const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

function view() {
  const sources = ['dnd-schema.js','dnd.js'].map(file=>fs.readFileSync(__dirname+'/'+file,'utf8'));
  const root = {querySelector:()=>({querySelectorAll:()=>[],isConnected:true})};
  const api = vm.runInNewContext(sources.join('\n')+'\ncreateDndView(root,dndSchema)', {root});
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
  api.action({go:'6'});
  api.action({level:'1'});
  assert.match(root.innerHTML,/● Scudo/);
  assert.match(root.innerHTML,/3<em> \/ 4/);
  assert.doesNotMatch(root.innerHTML,/data-delta/);
  api.action({go:'12'});
  assert.match(root.innerHTML,/Livello 1 · Scudo/);
  assert.match(root.innerHTML,/&lt;script&gt;/);
  api.select();
  assert.match(root.innerHTML,/28<em> \/ 36/);
});
