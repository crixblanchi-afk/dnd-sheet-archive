'use strict';
// All field names, including spaces inherited from the PDF, are significant.
function exampleSheet(schema) {
  const fields = {
    CharacterName:'Aeldrin', 'CharacterName 2':'Aeldrin', ClassLevel:'Mago 3 · Ladro 2',
    'Race ':'Alto elfo', Background:'Sapiente', Alignment:'Neutrale buono', XP:'7.250', PlayerName:'Andrea',
    AC:'15', Initiative:'+3', Speed:'9 m', Passive:'14', ProfBonus:'+3', Inspiration:'1',
    HDTotal:'3d6 + 2d8', HD:'2d6 + 1d8', HPMax:'36', HPCurrent:'28', HPTemp:'0',
    'Wpn Name':'Pugnale', 'Wpn1 AtkBonus':'+6', 'Wpn1 Damage':'1d4 + 3 perforanti',
    'Wpn Name 2':'Arco corto', 'Wpn2 AtkBonus ':'+6', 'Wpn2 Damage ':'1d6 + 3 perforanti',
    'Wpn Name 3':'Dardo di fuoco', 'Wpn3 AtkBonus  ':'+7', 'Wpn3 Damage ':'2d10 fuoco',
    AttacksSpellcasting:'Attacco furtivo · 1d6 una volta per turno.\nArco corto · gittata 24 / 96 m.',
    'Features and Traits':'Scurovisione · 18 m\nRetaggio fatato\nTrance\nRecupero arcano',
    'Feat+Traits':'Azione scaltra\nPuoi usare l’azione bonus per Scatto, Disimpegno o Nascondersi.',
    ProficienciesLang:'Comune, elfico, draconico, gergo ladresco.\nArmi semplici, archi, armature leggere, arnesi da scasso.',
    CP:'18', SP:'32', EP:'0', GP:'87', PP:'2',
    Equipment:'Grimorio rilegato in pelle\nFocus arcano di quarzo\nArnesi da scasso\nCorda di canapa · 15 m\nRazioni · 5 giorni\nPozione di guarigione × 2',
    Treasure:'Chiave di ottone con una stella incisa.\nFrammento della mappa del faro.',
    Age:'127 anni', Height:'1,79 m', Weight:'68 kg', Eyes:'Grigi', Skin:'Ambrata', Hair:'Argento',
    'PersonalityTraits ':'Prendo appunti su tutto, anche quando dovrei correre.', Ideals:'La conoscenza appartiene a tutti.',
    Bonds:'Devo ritrovare il mio maestro.', Flaws:'Non so resistere a una porta sigillata.',
    Backstory:'Sono cresciuto tra le carte nautiche di una biblioteca costiera. Ogni inverno, il custode rimuoveva dalle mappe la stessa piccola isola.\n\nLa notte in cui il faro si spense, il mio maestro sparì lasciandomi una chiave e una pagina strappata dal suo diario.',
    FactionName:'Custodi della marea', Allies:'Lys, cartografa del porto.\nOrin, custode del faro.',
    'Spellcasting Class 2':'Mago', 'SpellcastingAbility 2':'INT','SpellSaveDC  2':'15','SpellAtkBonus 2':'+7',
    'SlotsTotal 19':'4','SlotsRemaining 19':'1','SlotsTotal 20':'3','SlotsRemaining 20':'1'
  };
  schema.abilities.forEach(([, ,score,mod,save,box],i)=>{
    fields[score]=[8,16,14,18,12,10][i];
    fields[mod]=['−1','+3','+2','+4','+1','+0'][i];
    fields[save]=['−1','+3','+2','+7','+4','+0'][i];
    if(i===3||i===4)fields[box]=true;
  });
  schema.skills.forEach(([, ,key,box],i)=>{
    fields[key]=['+3','+1','+7','−1','+9','+10','+0','+0','+1','+1','+4','+4','+0','+6','+4','+1','+1','+7'][i];
    if([2,4,5,11,13,17].includes(i))fields[box]=[4,5].includes(i)?'expertise':true;
  });
  [['Dardo di fuoco','Luce','Mano magica','Prestidigitazione'],
   ['Armatura magica','Dardo incantato','Scudo','Identificare','Caduta morbida'],
   ['Passo velato','Immagine speculare','Invisibilità']].forEach((names,l)=>{
    names.forEach((name,i)=>{
      const [key,box]=schema.levels[l].rows[i];
      fields[key]=name;
      if(box&&i<3)fields[box]=true;
    });
  });
  return {name:'Aeldrin',fields,comments:{'HPCurrent':'Segna qui i danni subiti durante la sessione.',
    'Spells 1015':'L’armatura dura 8 ore.','Treasure':'Chiedere a Lys se riconosce il simbolo.'}};
}

function createDndView(root, schema) {
  const demo=exampleSheet(schema);
  const names=['Riepilogo','Identità','Salute','Caratteristiche','Abilità','Attacchi','Incantesimi','Inventario','Privilegi','Personalità','Aspetto','Storia e alleati','Commenti'];
  const paths=[
    'M3 11 12 3 21 11 M6 9v12h12V9 M10 21v-7h4v7',
    'M7 8a5 5 0 1 0 10 0a5 5 0 1 0-10 0 M3 22a9 7 0 0 1 18 0',
    'M12 21 4 13C-3 5 7 0 12 7 17 0 27 5 20 13Z M3 12h5l2-3 3 6 2-3h6',
    'M12 2 21 7v10l-9 5-9-5V7Z M3 7l9 15 9-15ZM3 17l9-15 9 15Z',
    'M3 6l2 2 3-4m3 2h10M3 12l2 2 3-4m3 2h10M3 18l2 2 3-4m3 2h10',
    'M3 21 19 5M14 4l7-1-1 7L9 18l-3-3Z M3 13l8 8',
    'M12 6Q6 2 2 5v15q5-3 10 0 5-3 10 0V5q-5-3-10 1v14M6 9l2 1m8 0 2-1',
    'M4 8q0-4 8-4t8 4v13H4ZM9 4V2h6v2M4 12h16M9 10v5h6v-5',
    'M12 2l3 7 7 3-7 3-3 7-3-7-7-3 7-3Z',
    'M3 4q9 4 18 0v7q0 7-9 11-9-4-9-11ZM7 10l2 1m6 0 2-1M9 15q3 3 6 0',
    'M2 12Q12-4 22 12 12 28 2 12ZM8 12a4 4 0 1 0 8 0a4 4 0 1 0-8 0',
    'M4 4l6-2 5 3 6-2v17l-6 2-5-3-6 2ZM10 2v17m5-14v17',
    'M3 3h18v14H9l-6 5ZM7 8h10M7 12h6'
  ];
  const icon=i=>`<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${paths[i]}"/></svg>`;
  const escape=value=>String(value??'').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
  const labelMap=new Map();
  let section=0,level=-1,menu=false,character=demo,blobs={},options,scroll=0,previousScroll=0,bookScroll=0;
  let fields={};
  const get=k=>escape(fields[k]??'')||'—';
  const checked=k=>fields[k]===true||fields[k]==='expertise';
  const marker=k=>fields[k]==='expertise'?'◆':checked(k)?'●':'○';
  const comments=()=>Object.entries(character.comments??{}).filter(([,v])=>String(v).trim());
  const go=(i,body,cls='')=>`<button class="${cls}" data-go="${i}">${body}</button>`;
  const title=t=>`<h3>${t}</h3>`;
  function row(key,label) {
    labelMap.set(key,label);
    return `<div class="line"><span>${escape(label)}</span><strong>${get(key)}</strong></div>`;
  }
  const rows=list=>list.map(([k,l])=>row(k,l)).join('');
  function block(k,l){
    labelMap.set(k,l);
    return title(l)+`<p class="prose">${get(k)}</p>`;
  }
  function picture(k,l){
    labelMap.set(k,l);
    let data=fields[k];
    if(!data)return '';
    if(String(data).startsWith('blob:'))data=blobs[data];
    const type=typeof data==='string'&&[['iVBOR','png'],['/9j/','jpeg'],['UklG','webp'],['R0lG','gif']].find(([prefix])=>data.startsWith(prefix));
    return title(l)+(type&&/^[A-Za-z0-9+/=\s]+$/.test(data)?
      `<img alt="${l}" src="data:image/${type[1]};base64,${data}">`:'Immagine non disponibile');
  }
  function adjust(i,label,value,max){
    const button=d=>`<button aria-label="${d<0?'Riduci':'Aumenta'} ${label}" data-index="${i}" data-delta="${d}" ${(d<0?value<=0:value>=max)?'disabled':''}>${d<0?'−':'+'}</button>`;
    const editable=character===demo&&!options.readOnly&&i<4;
    return `<div class="adjust">${editable?button(-1):''}<div><small>${label}</small><b>${escape(value)}${max===Infinity?'':`<em> / ${escape(max)}</em>`}</b></div>${editable?button(1):''}</div>`;
  }
  function health(){
    labelMap.set('HPCurrent','PF attuali');labelMap.set('HPMax','PF massimi');labelMap.set('HPTemp','PF temporanei');
    return adjust(0,'Punti ferita',fields.HPCurrent??'—',fields.HPMax??'—');
  }
  function stats(list){
    return `<div class="metrics">${list.map(([k,l])=>`<div><small>${l}</small><b>${get(k)}</b></div>`).join('')}</div>`;
  }
  function home(){
    return `<div class="hero">${icon(3)}<div><h2>${escape(character.name)}</h2><p>${get('ClassLevel')}</p></div></div>`+
      health()+stats([['AC','CA'],['Initiative','Iniziativa'],['Speed','Velocità']])+
      `<div class="scores">${schema.abilities.map(([,short,score,mod])=>go(3,`<small>${short}</small><b>${get(mod)}</b>`)).join('')}</div>
      <div class="quick">${[2,5,4,6,7,8].map(i=>go(i,icon(i)+names[i])).join('')}</div>`;
  }
  const cast=[['Spellcasting Class 2','Classe'],['SpellcastingAbility 2','Caratteristica'],['SpellSaveDC  2','CD salvezza'],['SpellAtkBonus 2','Bonus attacco']];
  function magic(){
    if(level<0)return '<div class="casting">'+rows(cast)+'</div>'+
      schema.levels.map(({title,total,spent,rows},n)=>{
        const count=rows.filter(([k,b])=>fields[k]||checked(b)).length;
        const slots=n&&fields[total]!=null?` · ${remaining(total,spent)}/${get(total)} slot`:'';
        return `<button class="tier" data-level="${n}"><span>${title}</span><b>${count} ${count===1?"noto":"noti"}${slots} ›</b></button>`;
      }).join('');
    const spell=schema.levels[level];
    const items=spell.rows.filter(([k,b])=>fields[k]||checked(b));
    let out='';
    if(level){
      const max=fields[spell.total];
      if(max!=null&&max!=='')out+=adjust(level+1,'Slot rimasti',remaining(spell.total,spell.spent),max);
      out+=row(spell.spent,'Slot consumati')+row(spell.total,'Slot totali');
      out+='<p class="legend">● Preparato　 ○ Non preparato</p>';
    }
    return out+(items.map(([k,b])=>`<div class="spell">${b?marker(b):'✦'} ${get(k)}</div>`).join('')||'<p>Nessun incantesimo annotato.</p>');
  }
  function remaining(total,spent){
    const n=Number(fields[total])-Number(fields[spent]||0);
    return Number.isSafeInteger(n)&&n>=0?n:'—';
  }
  function content(i){
    switch(i){
      case 0:return home();
      case 1:return row('CharacterName','Nome')+rows(schema.identity)+row('Inspiration','Ispirazione')+row('ProfBonus','Competenza')+row('Passive','Percezione passiva');
      case 2:return health()+adjust(1,'PF temporanei',fields.HPTemp??'—',Infinity)+
        rows([['AC','Classe armatura'],['Initiative','Iniziativa'],['Speed','Velocità'],['HDTotal','Dadi vita totali'],['HD','Dadi vita rimasti']])+
        title('Tiri salvezza contro morte')+schema.death.map((group,n)=>{
          const label=n?'Fallimenti':'Successi';
          group.forEach((k,j)=>labelMap.set(k,label+' '+(j+1)));
          return `<div class="line">${label}<strong>${group.map(marker).join(' ')}</strong></div>`;
        }).join('');
      case 3:return '<p class="legend">Punteggio · Modificatore · Salvezza</p>'+schema.abilities.map(([name,,score,mod,save,box])=>{
        [score,mod,save,box].forEach((k,j)=>labelMap.set(k,name+' · '+['Punteggio','Modificatore','Salvezza','Competenza'][j]));
        return `<div class="ability"><b>${name}</b><span>${get(score)}</span><span>${get(mod)}</span><span>${marker(box)} ${get(save)}</span></div>`;
      }).join('')+'<p class="legend">● Competente nel tiro salvezza</p>'+row('ProfBonus','Bonus competenza');
      case 4:return '<p class="legend">● Competenza　 ◆ Maestria</p>'+schema.skills.map(([name,ability,k,b])=>{
        labelMap.set(b,name+' · Competenza');
        return row(k,marker(b)+' '+name+' · '+ability);
      }).join('')+row('Passive','Percezione passiva');
      case 5:return schema.attacks.map(([name,bonus,damage],n)=>title('Attacco '+(n+1))+row(name,'Nome')+row(bonus,'Bonus')+row(damage,'Danni e tipo')).join('')+block('AttacksSpellcasting','Attacchi e incantesimi');
      case 6:return magic();
      case 7:return title('Monete')+rows(schema.coins)+block('Equipment','Equipaggiamento')+block('Treasure','Tesoro');
      case 8:return block('Features and Traits','Privilegi e tratti')+block('Feat+Traits','Altri privilegi e tratti')+block('ProficienciesLang','Competenze e linguaggi');
      case 9:return schema.traits.map(([k,l])=>block(k,l)).join('');
      case 10:return picture('CharacterAppearanceImage','Ritratto')+rows(schema.appearance);
      case 11:return row('CharacterName 2','Nome sulla seconda pagina')+block('Backstory','Storia')+block('FactionName','Fazione')+picture('FactionSymbolImage','Simbolo')+block('Allies','Alleati e organizzazioni');
      case 12:return comments().map(([k,v])=>title(escape(labelMap.get(k)??k))+`<p class="prose">${escape(v)}</p>`).join('')||'Nessun commento.';
    }
  }
  function mapFields(){
    labelMap.clear();
    for(let i=1;i<12;i++)if(i!==6)content(i);
    rows(cast);
    schema.levels.forEach(({title,total,spent,rows})=>{
      if(total){labelMap.set(total,title+' · Slot totali');labelMap.set(spent,title+' · Slot consumati');}
      rows.forEach(([k,b],i)=>{
        const l=title+' · '+(fields[k]||('Riga '+(i+1)));
        labelMap.set(k,l);
        if(b)labelMap.set(b,l+' · Preparato');
      });
    });
  }
  function render(next){
    if(next)options=next;
    fields={...character.fields};
    if(character===demo){
      const [hp,temp,one,two]=options.values;
      Object.assign(fields,{HPCurrent:hp,HPTemp:temp,'SlotsRemaining 19':4-one,'SlotsRemaining 20':3-two});
    }
    if(!labelMap.size)mapFields();
    const heading=menu?'Indice':level>=0?schema.levels[level].title:names[section];
    const body=menu?`<div class="toc">${names.map((n,i)=>go(i,icon(i)+n,section===i?'current':'')).join('')}</div>`:content(section);
    root.innerHTML=`<article class="ink"><div class="bar">
      <button data-menu aria-label="${menu?'Chiudi indice':'Indice'}">${menu?'×':'☰'}</button>
      <strong>${heading}</strong><button data-go="0" aria-label="Riepilogo">${icon(0)}</button>
      </div><div class="sheetBody">${body}</div>
      <footer><button data-step="-1" aria-label="Precedente">‹</button>
      <button data-center><small>${character!==demo?'Sola lettura':options.status}</small><span></span></button>
      <button data-step="1" aria-label="Successiva">›</button></footer></article>`;
    const pane=root.querySelector('.sheetBody');
    pane.scrollTop=scroll;
    function update(){
      if(!pane.isConnected)return;
      scroll=pane.scrollTop;
      const more=pane.scrollHeight>pane.clientHeight+1;
      const where=menu?'Torna alla scheda':level>=0?'Grimorio':section?'Indice':'Tutte le sezioni';
      root.querySelector('footer span').textContent=where+(more?' · '+(scroll>1?'↑':'')+(scroll+pane.clientHeight<pane.scrollHeight-1?'↓':''):'');
    }
    pane.onscroll=update;
    pane.querySelectorAll('img').forEach(img=>img.onload=update);
    update();
  }
  function move(i){
    section=(i+names.length)%names.length;
    level=-1;menu=false;scroll=0;render();
  }
  function step(dir){
    const pane=root.querySelector('.sheetBody');
    if(dir>0?pane.scrollTop+pane.clientHeight<pane.scrollHeight-1:pane.scrollTop>1){
      pane.scrollTop+=dir*(pane.clientHeight-54);
    }else if(menu){toggleMenu();}
    else if(level>=0){level=(level+dir+10)%10;scroll=0;render();}
    else move(section+dir);
  }
  function toggleMenu(){
    if(!menu)previousScroll=scroll;
    menu=!menu;
    scroll=menu?0:previousScroll;
    render();
  }
  function action(data){
    if(data.go!=null)move(Number(data.go));
    else if(data.level!=null){bookScroll=scroll;level=Number(data.level);scroll=0;render();}
    else if(data.menu!=null||data.center!=null){
      if(data.center!=null&&level>=0&&!menu){level=-1;scroll=bookScroll;render();}
      else toggleMenu();
    }else return false;
    return true;
  }
  function select(c=demo,images={}){
    character=c;blobs=images;labelMap.clear();move(0);
  }
  return {render,step,action,select,keys:()=>Array.from(labelMap.keys())};
}
