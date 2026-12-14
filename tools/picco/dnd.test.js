const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

function view() {
  const sources = ['dnd-schema.js','dnd.js'].map(file=>fs.readFileSync(__dirname+'/'+file,'utf8'));
  const root = {querySelector:()=>({querySelectorAll:()=>[],isConnected:true,clientWidth:320,scrollWidth:320})};
  const api = vm.runInNewContext(sources.join('\n')+'\ncreateDndView(root,dndSchema)', {root,structuredClone});
  api.render({values:[28,0,3,2],readOnly:false,status:'Locale'});
  return {api,root};
}

test('D&D covers the three PDF pages and both pictures',()=>{
  const {api}=view();
  const names=require('../../assets/sheet/fields.json').map(f=>f.name);
  const extra=[1,2,3].flatMap(i=>['PiccoRange'+i,'PiccoAmmo'+i]);
  assert.deepEqual(new Set(api.keys()),new Set([...names,...extra,'CharacterAppearanceImage','FactionSymbolImage']));
});

test('cantrips have one row of three stats and caster class belongs to Identity',()=>{
  const {api,root}=view();
  api.action({go:'3'});
  assert.doesNotMatch(root.innerHTML,/Spellcasting Class 2/);
  assert.match(root.innerHTML,/class="group casting" style="--n:3"/);
  assert.match(root.innerHTML,/SpellcastingAbility 2" data-kind="text".*SpellSaveDC  2" data-kind="number".*SpellAtkBonus 2" data-kind="number"/);
  api.action({go:'6'});
  assert.match(root.innerHTML,/Spellcasting Class 2.*Classe da incantatore/);
});

test('preview separates prepared spells from spent slots',()=>{
  const {api,root}=view();
  api.select({name:'<img>',fields:{'Spells 1015':'Scudo','Check Box 251':true,
    'SlotsTotal 19':'4','SlotsRemaining 19':'1'},comments:{'Spells 1015':'<script>test</script>'}});
  assert.doesNotMatch(root.innerHTML,/<img|data-delta/);
  api.action({go:'11'});
  assert.match(root.innerHTML,/data-field="Check Box 251"[^>]*aria-pressed="true".*?>Scudo</);
  assert.doesNotMatch(root.innerHTML,/Rimasti/);
  assert.match(root.innerHTML,/class="slotPair">.*SlotsTotal 19.*SlotsRemaining 19/);
  assert.match(root.innerHTML,/data-field="SlotsTotal 19".*Slot totali<.*>4</);
  assert.match(root.innerHTML,/data-field="SlotsRemaining 19".*Usati<.*>1</);
  assert.match(root.innerHTML,/class="group cards written" style="--n:2"/);
  assert.match(root.innerHTML,/class="group cards vacant" style="--n:3"/);
  assert.match(root.innerHTML,/data-field="Spells 1023"[^>]*><b><\/b>/);
  assert.doesNotMatch(root.innerHTML,/>\+ \d+</);
  assert.doesNotMatch(root.innerHTML,/data-delta/);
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
  const c={name:'Lys',fields:{},comments:{HPCurrent:'Nota'},updatedAt:stamp,clocks:{name:stamp}};
  let copy;
  api.render({values:[28,0,3,2],previewChanged:v=>copy=v});
  api.select(c);
  api.action({field:'Check Box 23',kind:'skill'});
  assert.equal(copy.fields['Check Box 23'],true);
  assert.equal(copy.clocks['field:Check Box 23'],copy.updatedAt);
  assert.equal(copy.clocks.name,stamp);
  assert.deepEqual(copy.comments,c.comments);
  assert.equal(copy.clockFloor,stamp);
  assert.deepEqual(c.fields,{});
});

test('dice in the footer accumulate, expire independently and clear without editing',()=>{
  const {root,api}=view();
  api.render({values:[28,0,3,2],readOnly:true});
  assert.match(root.innerHTML,/data-dice aria-label="Lancia dadi"[^>]*>\s*<svg/);
  assert.doesNotMatch(root.innerHTML,/>Dadi<\/button>/);
  const timers=new Set();
  const element=()=>({
    children:[],append(b){this.children.push(b)},prepend(b){this.children.unshift(b)},
    replaceChildren(){this.children=[]}
  });
  const bar=element(),output=element();
  const create=vm.runInNewContext(fs.readFileSync(__dirname+'/dnd.js','utf8')+'\ncreateDice',{
    document:{createElement:element},Math:{floor:Math.floor,random:()=>0.99999},
    setTimeout(fn,ms){assert.equal(ms,20000);timers.add(fn);return fn},
    clearTimeout(fn){timers.delete(fn)}
  });
  const dice=create({querySelector:key=>key==='output'?output:bar});
  dice.open(false);
  assert.equal(bar.children.length,8);
  bar.children[5].onclick();
  bar.children[1].onclick();
  bar.children[7].onclick();
  assert.ok(bar.hidden);
  assert.equal(output.children[0].className,'die d20');
  assert.equal(output.children[1].className,'die d6');
  assert.equal(output.children[2].textContent,'Totale 26');
  timers.values().next().value();
  assert.equal(output.children.length,1);
  assert.equal(output.children[0].textContent,'6');
  dice.open(true);
  bar.children[8].onclick();
  assert.equal(output.children[2].textContent,'Totale 24 · Critico');
  timers.values().next().value();
  assert.equal(output.children.length,0);
  for(let i=0;i<13;i++)bar.children[6].onclick();
  assert.equal(output.children[12].textContent,'Totale 1200');
  output.children[0].onclick();
  assert.equal(timers.size,0);
  assert.equal(output.children.length,0);
});

test('passive perception stays on Character and all saves belong to Skills',()=>{
  const {root,api}=view();
  const schema=vm.runInNewContext(fs.readFileSync(__dirname+'/dnd-schema.js','utf8')+'\ndndSchema');
  const character=root.innerHTML;
  assert.match(character,/data-field="Passive"/);
  api.action({go:'1'});
  const skills=root.innerHTML;
  assert.doesNotMatch(skills,/data-field="Passive"|class="legend"/);
  for(const [,,,mod,save,box] of schema.abilities){
    assert.ok(character.includes('data-field="'+mod+'"'));
    for(const key of [save,box]){
      const attr='data-field="'+key+'"';
      assert.ok(!character.includes(attr));
      assert.equal(skills.split(attr).length,2);
    }
  }
  assert.equal(skills.match(/data-kind="skill"/g).length,18);
});

test('attacks keep the original note and separate range and ammo from PDF damage',()=>{
  const {root,api}=view();
  api.select({name:'Lys',fields:{'Wpn1 Damage':'old value',PiccoRange1:'special',PiccoAmmo1:'0',AttacksSpellcasting:'Nota originale'}});
  api.action({go:'2'});
  assert.doesNotMatch(root.innerHTML,/<small>/);
  assert.match(root.innerHTML,/data-field="Wpn1 Damage"[^>]*aria-label="Danni e tipo 1"><b>old value<\/b>/);
  assert.equal(root.innerHTML.match(/data-field="Wpn[123] Damage *"/g).length,3);
  assert.match(root.innerHTML,/Note su attacchi e incantesimi/);
  assert.match(root.innerHTML,/Nota originale/);
  assert.match(root.innerHTML,/>special<.*>0</s);
  for(const n of [1,2,3]){
    assert.ok(root.innerHTML.includes('data-field="PiccoRange'+n+'" data-kind="text"'));
    assert.ok(root.innerHTML.includes('data-field="PiccoAmmo'+n+'" data-kind="number"'));
  }
});

test('inventory groups five editable amounts below treasure',()=>{
  const {root,api}=view();
  api.action({go:'4'});
  const html=root.innerHTML;
  assert.match(html,/data-field="Equipment".*class="treasury".*data-field="Treasure".*class="group coins"/s);
  const coins=html.split('class="group coins"')[1].split('</div>')[0];
  assert.deepEqual([...coins.matchAll(/data-field="([^"]+)" data-kind="number"/g)].map(m=>m[1]),
    ['CP','SP','EP','GP','PP']);
});

test('magic follows the sheet in both directions and keeps every level directly accessible',()=>{
  const {api,root}=view();
  api.action({go:'2'});
  for(const field of ['Spells 1014','Spells 1015','Spells 1046','Equipment']){
    api.step(1);
    assert.ok(root.innerHTML.includes('data-field="'+field+'"'));
  }
  for(const field of ['Spells 1046','Spells 1015','Spells 1014','Wpn Name']){
    api.step(-1);
    assert.ok(root.innerHTML.includes('data-field="'+field+'"'));
  }
  api.action({go:'19'});
  assert.match(root.innerHTML,/Spells 10108/);
  api.step(1);
  assert.match(root.innerHTML,/Equipment/);
});

test('each spell, prepared flag and slot retains its own PDF key, even with holes and duplicate names',()=>{
  const {api,root}=view();
  const schema=vm.runInNewContext(fs.readFileSync(__dirname+'/dnd-schema.js','utf8')+'\ndndSchema');
  let saved;
  api.render({values:[28,0,3,2],previewChanged:c=>saved=c});
  api.select({name:'Lys',fields:{'Spells 1023':'Scudo','Spells 1024':'Scudo','Check Box 251':true,'SlotsTotal 22':'1'}});
  schema.levels.forEach(({rows,total,spent},n)=>{
    api.action({go:String(n?10+n:3)});
    const keys=[...root.innerHTML.matchAll(/data-field="([^"]+)"/g)].map(m=>m[1]);
    for(const key of [...rows.flat(),total,spent].filter(Boolean))
      assert.equal(keys.filter(k=>k===key).length,1,key);
  });
  api.action({go:'3'});
  api.step(1);
  assert.match(root.innerHTML,/Check Box 251/);
  api.action({field:'Check Box 309',kind:'check'});
  assert.deepEqual(saved.fields,{'Spells 1023':'Scudo','Spells 1024':'Scudo','Check Box 251':true,'SlotsTotal 22':'1','Check Box 309':true});
  api.step(1);
  assert.match(root.innerHTML,/SlotsTotal 22/);
});

test('navigation skips comments even when the character has annotations',()=>{
  const {api,root}=view();
  api.action({menu:''});
  assert.equal(root.innerHTML.match(/data-go=/g).length,9);
  assert.doesNotMatch(root.innerHTML,/Commenti|data-go="9"/);
  api.action({menu:''});
  api.step(-1);
  assert.match(root.innerHTML,/Backstory/);
  assert.equal(api.action({go:'9'}),false);
  api.step(1);
  assert.match(root.innerHTML,/HPCurrent/);
});
