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
  const demo=exampleSheet(schema);
  const pages=['Personaggio','Abilità','Attacchi','Magia','Inventario','Privilegi','Identità','Personalità','Storia','Commenti'];
  const symbols=[3,4,5,6,7,8,1,9,11,12];
  const labels=new Map();
  const cast=[['Spellcasting Class 2','Classe'],['SpellcastingAbility 2','Caratt.'],['SpellSaveDC  2','CD'],['SpellAtkBonus 2','Attacco']];
  let section=0,leaf=0,menu=false,character=demo,blobs={},options,fields,comments,editor;
  const writable=()=>character===demo?!options.readOnly:!character.locked;
  const val=k=>escape(fields[k]??(k==='CharacterName'?character.name:''))||'—';
  function field(k,l,kind='text',cls='',label=true){
    labels.set(k,l);
    return `<button class="field ${cls}" data-field="${escape(k)}" data-kind="${kind}" aria-label="${escape(l)}">${label?'<small>'+escape(l)+'</small>':''}<b>${val(k)}</b></button>`;
  }
  const number=(k,l,cls='')=>field(k,l,'number',cls);
  const group=(body,n=2,cls='')=>`<div class="group ${cls}" style="--n:${n}">${body}</div>`;
  const pair=items=>group(items.map(([k,l])=>field(k,l)).join(''),2,'pairs');
  function mark(k,l,skill=false){
    labels.set(k,l);
    const v=fields[k];
    return `<button class="mark" data-field="${escape(k)}" data-kind="${skill?'skill':'check'}" aria-label="${escape(l)}">${v==='expertise'?'◆':v===true?'●':'○'}</button>`;
  }
  function note(k,l,i,cls='',comment=false){
    if(!comment)labels.set(k,l);
    const value=comment?escape(comments[k]):val(k);
    return `<div class="note ${cls}" role="button" tabindex="0" data-field="${escape(k)}" data-kind="${comment?'comment':'memo'}"><h3>${icon(i)}${escape(l)}</h3><div>${value}</div></div>`;
  }
  function picture(k,l){
    labels.set(k,l);
    let data=fields[k];
    if(!data)return '';
    if(String(data).startsWith('blob:'))data=blobs[data];
    const type=typeof data==='string'&&[['iVBOR','png'],['/9j/','jpeg'],['UklG','webp'],['R0lG','gif']].find(([prefix])=>data.startsWith(prefix));
    return type&&/^[A-Za-z0-9+/=\s]+$/.test(data)?
      `<img alt="${l}" src="data:image/${type[1]};base64,${data}">`:'Immagine non disponibile';
  }
  const crest=()=>`<div class="crest">${icon(3)}${field('CharacterName','Nome','text','',false)}${icon(3)}</div>`;
  function home(){
    return crest()+group(field('ClassLevel','Classe e livello','text','',false)+field('Race ','Razza','text','',false),2,'subtitle')+
      group(number('AC','CA','shield')+number('Initiative','Iniziativa','round')+field('Speed','Velocità','text','shield'),3,'combat')+
      group(number('HPCurrent','Punti ferita')+number('HPMax','Massimi')+number('HPTemp','Temp.'),3,'heart')+
      group(field('HD','Dadi vita')+field('HDTotal','Totali')+
        '<div class="death">'+schema.death.map((keys,i)=>'<div>'+(i?'✕':'✓')+keys.map((k,j)=>mark(k,(i?'Fallimenti ':'Successi ')+(j+1))).join('')+'</div>').join('')+'</div>',3,'dice')+
      group(schema.abilities.map(([name,abbr,score,mod,save,box])=>
        `<div class="ability"><small>${abbr}</small><div>${field(mod,name+' · Mod.','number','mod',false)}${field(score,name,'number','score',false)}</div><div class="save">${mark(box,name+' · Competenza')}TS ${field(save,name+' · TS','number','',false)}</div></div>`).join(''),3,'six')+
      group(number('ProfBonus','Competenza')+number('Passive','Perc. passiva')+number('Inspiration','Ispirazione'),3,'passive');
  }
  function skills(){
    return group(schema.abilities.map(([name,abbr,,mod])=>{
      const items=schema.skills.filter(([,a])=>a===abbr);
      if(!items.length)return '';
      return `<div class="skillBox"><h3>${name} <b>${val(mod)}</b></h3>`+
        items.map(([l,,k,b])=>`<div>${mark(b,l+' · Competenza',true)}${field(k,l,'number')}</div>`).join('')+'</div>';
    }).join(''),2,'skills')+'<div class="legend">● Competenza　 ◆ Maestria</div>'+number('Passive','Percezione passiva','passive');
  }
  function magic(){
    return group(cast.map(([k,l],i)=>field(k,l,i>1?'number':'text')).join(''),2,'casting')+
      group(schema.levels.map(({title,total,spent,rows},n)=>{
        const count=rows.filter(([k])=>fields[k]).length;
        const max=fields[total],left=Number(max)-Number(fields[spent]||0);
        const slots=n&&max!=null&&max!==''?`<span>${left>=0?left:'—'}/${val(total)} slot</span>`:'';
        return `<button class="tier" data-go="${10+n}" aria-label="${title}"><b>${n||'✦'}</b><div>${n?'Livello '+n:title}<small>${count} noti</small>${slots}</div></button>`;
      }).join(''),2,'book');
  }
  function spells(n){
    const {title,total,spent,rows}=schema.levels[n];
    const left=Number(fields[total])-Number(fields[spent]||0);
    return `<div class="spellHead"><button data-go="3" aria-label="Grimorio">${icon(6)}${n||'✦'}</button>`+
      (n?number(total,'Slot totali')+number(spent,'Usati')+`<div><small>Rimasti</small>${Number.isInteger(left)&&left>=0?left:'—'}</div>`:'Trucchetti')+'</div>'+
      (n?'<div class="legend">● Preparato　 ○ Non preparato</div>':'')+
      group(rows.map(([k,b],j)=>{
        const l=title+' · '+(fields[k]||('Riga '+(j+1)));
        return '<div class="spell">'+(b?mark(b,l+' · Preparato'):'✦')+field(k,l,'text','',false)+'</div>';
      }).join(''),2,'folio');
  }
  function content(i){
    switch(i){
      case 0:return home();
      case 1:return skills();
      case 2:return schema.attacks.map(([k,b,d],j)=>'<div class="attack">'+icon(5)+field(k,'Attacco '+(j+1))+number(b,'Bonus')+field(d,'Danni e tipo')+'</div>').join('')+note('AttacksSpellcasting','Attacchi e incantesimi',5,'large');
      case 3:return magic();
      case 4:return group(schema.coins.map(([k,l])=>number(k,l)).join(''),5,'coins')+note('Equipment','Equipaggiamento',7,'pack')+note('Treasure','Tesoro',8,'large');
      case 5:return note('Features and Traits','Privilegi e tratti',8,'large')+note('Feat+Traits','Altri privilegi e tratti',3,'large')+note('ProficienciesLang','Competenze e linguaggi',6,'large');
      case 6:return crest()+pair(schema.identity)+picture('CharacterAppearanceImage','Ritratto')+pair(schema.appearance);
      case 7:return schema.traits.map(([k,l],j)=>note(k,l,[1,8,2,9][j],'personal')).join('');
      case 8:return field('CharacterName 2','Nome sulla seconda pagina')+note('Backstory','Storia',11,'large')+field('FactionName','Fazione')+picture('FactionSymbolImage','Simbolo')+note('Allies','Alleati e organizzazioni',1,'large');
      case 9:return Object.entries(comments).map(([k])=>note(k,labels.get(k)??k,12,'',true)).join('')||'<p>Nessun commento.</p>';
      default:return spells(i-10);
    }
  }
  function pane(){return root.querySelector('.leaves')}
  function position(){
    const el=pane();
    if(!el?.clientWidth)return;
    const last=Math.max(0,Math.round(el.scrollWidth/el.clientWidth)-1);
    leaf=Math.min(leaf,last);
    el.scrollLeft=leaf*el.clientWidth;
    return last;
  }
  function render(next){
    if(next)options=next;
    fields={...character.fields};
    comments={...character.comments};
    if(character===demo){
      Object.assign(fields,options.local?.fields);
      Object.assign(comments,options.local?.comments);
      const [hp,temp,one,two]=options.values;
      Object.assign(fields,{HPCurrent:hp,HPTemp:temp,'SlotsRemaining 19':fields['SlotsTotal 19']-one,'SlotsRemaining 20':fields['SlotsTotal 20']-two});
    }
    if(!labels.size)for(let i=0;i<20;i++)if(i!==9)content(i);
    const index=()=>group(pages.map((l,i)=>`<button data-go="${i}" class="${i===(section>=10?3:section)?'current':''}">${icon(symbols[i])}${l}</button>`).join(''),2,'toc');
    root.innerHTML=`<article class="ink"><div class="leaves">${menu?index():content(section)}</div>
      <nav><button data-step="-1" aria-label="Precedente">‹</button><button data-menu aria-label="Indice">${menu?'×':'☰'}</button><button data-step="1" aria-label="Successiva">›</button></nav></article>`;
    position();
  }
  function move(i,last=false){
    section=(i+20)%20;menu=false;leaf=last?Infinity:0;render();
  }
  let bookmark=0;
  function toggle(){
    if(!menu)bookmark=leaf;
    menu=!menu;leaf=menu?0:bookmark;render();
  }
  function step(dir){
    if(editor)return;
    if(menu)return toggle();
    const last=position()||0;
    if(dir>0?leaf<last:leaf>0){leaf+=dir;position();return}
    if(section>=10)move(section+dir<10||section+dir>19?3:section+dir,dir<0);
    else move((section+dir+10)%10,dir<0);
  }
  function store(k,kind,v){
    if(!writable())return;
    if(character===demo){
      const error=options.edit(k,kind,v,labels.get(k)??k);
      if(error)return error;
    }else{
      const data=kind==='comment'?character.comments:character.fields;
      const changed=[];
      const update=(obj,key,value,clock)=>{
        if(obj[key]===value)return;
        obj[key]=value;
        changed.push(clock);
      };
      if(kind!=='comment'&&['CharacterName','CharacterName 2'].includes(k)){
        update(character,'name',v,'name');
        for(const name of ['CharacterName','CharacterName 2'])update(data,name,v,'field:'+name);
      }else update(data,k,v,(kind==='comment'?'comment:':'field:')+k);
      if(!changed.length)return;
      // Preserve the clock floor of older JSON backups when updating individual fields.
      if(character.updatedAt){
        character.clocks??={};
        character.clockFloor??=character.updatedAt;
        let time=Date.now();
        for(const stamp of [character.updatedAt,character.clockFloor,...Object.values(character.clocks)]){
          const date=Date.parse(stamp);
          if(Number.isFinite(date))time=Math.max(time,date+1);
        }
        character.updatedAt=new Date(time).toISOString();
        for(const key of changed)character.clocks[key]=character.updatedAt;
      }
      options.previewChanged?.(character);
    }
    labels.clear();
    render();
  }
  function edit(k,kind){
    const value=(kind==='comment'?comments[k]:fields[k]??(k==='CharacterName'?character.name:''))??'';
    if(writable()&&(kind==='check'||kind==='skill')){
      return store(k,kind,value===true?(kind==='skill'?'expertise':false):value==='expertise'?false:true);
    }
    const dialog=document.createElement('dialog');
    editor=dialog;
    dialog.className='writer';
    const label=labels.get(k)??k;
    dialog.innerHTML=`<div><strong>${escape(label)}</strong><textarea inputmode="none" aria-label="Valore" spellcheck="false"></textarea><output></output><div class="keys"></div><div class="commands"><button data-cancel>Annulla</button><button data-ok>Salva</button></div></div>`;
    document.body.append(dialog);
    const input=dialog.querySelector('textarea'),keys=dialog.querySelector('.keys');
    input.value=String(value);
    root.scrollIntoView({block:'nearest',inline:'nearest'});
    function fit(){
      const r=root.getBoundingClientRect();
      const width=Math.min(r.width,innerWidth,innerHeight*.65),height=Math.min(r.height,innerHeight);
      const left=Math.max(0,Math.min(r.left+(r.width-width)/2,innerWidth-width));
      const top=Math.max(0,Math.min(r.top,innerHeight-height));
      Object.assign(dialog.style,{left:left+'px',top:top+'px',width:width+'px',height:height+'px'});
    }
    fit();
    const observer=new ResizeObserver(fit);
    observer.observe(root);
    window.addEventListener('resize',fit);
    const accents={a:'àáâäãå',e:'èéêë',i:'ìíîï',o:'òóôöõ',u:'ùúûü',c:'ç',n:'ñ'};
    let mode=kind==='number'?'123':'abc',upper=false,caps=false,shiftTime=0;
    let press=null;
    function keyboard(){
      dialog.classList.toggle('numeric',mode==='123');
      keys.dataset.mode=mode;
      const lines={
        abc:['qwertyuiop','asdfghjkl','⇧zxcvbnm⌫'],
        '123':['789+','456−','123/','0.,⌫'],
        sym:['1234567890','@#€%&-+()','*":;!?/’⌫'],
        more:['~`|•√π÷×{}','£$¥^°=_[]','\\<>«»\'…⌫']
      };
      const bottom={
        abc:['?123',',','Spazio','.','↵'],
        '123':['abc','#+=','Spazio','↵'],
        sym:['abc','#+=','Spazio',',','.','↵'],
        more:['abc','?123','Spazio',',','.','↵']
      };
      const key=c=>{
        const alt=mode==='abc'&&accents[c.toLowerCase()];
        const hint=alt?(upper?alt.toUpperCase():alt):'';
        const fn=['⇧','⌫','↵','?123','abc','#+='].includes(c);
        const label={'⇧':'Maiuscole','⌫':'Cancella','↵':'A capo','?123':'Numeri e simboli','#+=':'Altri simboli','abc':'Lettere'}[c];
        const attr=c==='⇧'?' aria-pressed="'+upper+'"':'';
        return `<button data-key="${escape(c)}" class="${fn?'functionKey':''}"${attr}${label?' aria-label="'+label+'"':''}${hint?' data-alt="'+hint+'" data-hint="'+hint[0]+'"':''}>${caps&&c==='⇧'?'⇪':escape(c)}</button>`;
      };
      keys.innerHTML=lines[mode].map(line=>'<div>'+Array.from(upper?line.toUpperCase():line,key).join('')+'</div>').join('')+
        '<div>'+bottom[mode].map(key).join('')+'</div>';
    }
    function insert(c){
      let a=input.selectionStart,z=input.selectionEnd;
      if(c==='⌫'&&a===z&&a)a-=Array.from(input.value.slice(0,a)).pop().length;
      input.setRangeText(({'⌫':'','Spazio':' ','↵':'\n','−':'-'})[c]??c,a,z,'end');
      if(upper&&!caps){upper=false;keyboard()}
      input.focus();input.scrollTop=input.scrollHeight;
    }
    function cancelPress(){
      if(!press)return;
      clearTimeout(press.timer);
      press.popup?.remove();
      press=null;
    }
    function showVariants(){
      const {button,rect}=press;
      const popup=document.createElement('div');
      popup.className='variants';
      for(const char of button.dataset.alt){
        const item=document.createElement('span');
        item.textContent=char;
        popup.append(item);
      }
      keys.append(popup);
      const bounds=keys.getBoundingClientRect();
      const left=Math.max(0,Math.min(bounds.width-popup.offsetWidth,rect.left+rect.width/2-bounds.left-popup.firstChild.offsetWidth/2));
      popup.style.left=left+'px';
      popup.style.top=(rect.top-bounds.top-popup.offsetHeight-3)+'px';
      press.popup=popup;
      press.choice=popup.firstChild;
      press.choice.className='selected';
    }
    keys.oncontextmenu=e=>e.preventDefault();
    keys.onpointerdown=e=>{
      const button=e.target.closest('[data-alt]');
      if(!button||!e.isPrimary||e.button!==0)return;
      cancelPress();
      button.onclick=null;
      button.setPointerCapture(e.pointerId);
      press={button,id:e.pointerId,rect:button.getBoundingClientRect(),timer:setTimeout(showVariants,420)};
    };
    keys.onpointermove=e=>{
      if(!press||press.id!==e.pointerId)return;
      const {popup,rect}=press;
      const x=e.clientX,y=e.clientY;
      if(!popup){
        if(x<rect.left-6||x>rect.right+6||y<rect.top-6||y>rect.bottom+6)clearTimeout(press.timer);
        return;
      }
      const box=popup.getBoundingClientRect();
      const overKey=x>=rect.left&&x<=rect.right&&y>=rect.top&&y<=rect.bottom;
      const inside=x>=box.left&&x<=box.right&&y>=box.top-12&&y<=rect.bottom;
      const choice=overKey?popup.firstChild:inside?Array.from(popup.children).find(item=>x<=item.getBoundingClientRect().right):null;
      press.choice?.classList.remove('selected');
      press.choice=choice;
      choice?.classList.add('selected');
    };
    keys.onpointerup=e=>{
      if(!press||press.id!==e.pointerId)return;
      const {popup,choice,button,rect}=press;
      const outside=e.clientX<rect.left||e.clientX>rect.right||e.clientY<rect.top||e.clientY>rect.bottom;
      cancelPress();
      if(popup||outside){
        // Consume the click generated by this pointer release, including a cancelled hold.
        button.onclick=event=>{if(event.detail)event.stopPropagation();button.onclick=null};
        if(popup&&choice)insert(choice.textContent);
      }
    };
    keys.onpointercancel=keys.onlostpointercapture=e=>{if(press?.id===e.pointerId)cancelPress()};
    dialog.onclose=()=>{cancelPress();observer.disconnect();window.removeEventListener('resize',fit);dialog.remove();editor=null};
    if(writable())keyboard();
    else{
      input.readOnly=true;
      dialog.querySelector('[data-ok]').hidden=true;
      dialog.querySelector('[data-cancel]').textContent='Chiudi';
    }
    dialog.onpointerdown=e=>{if(e.target.closest('button'))e.preventDefault()};
    dialog.onclick=e=>{
      const b=e.target.closest('button');
      if(!b)return;
      if(b.hasAttribute('data-cancel'))return dialog.close();
      if(b.hasAttribute('data-ok')){
        const error=store(k,kind,input.value);
        if(error)dialog.querySelector('output').textContent=error;
        else dialog.close();
        return;
      }
      const c=b.dataset.key;
      if(['abc','?123','#+='].includes(c)){
        mode={'abc':'abc','?123':kind==='number'&&mode==='abc'?'123':'sym','#+=':mode==='123'?'sym':'more'}[c];
        caps=upper=false;keyboard();return;
      }
      if(c==='⇧'){
        const now=performance.now();
        caps=upper&&!caps&&now-shiftTime<400;
        upper=caps||!upper;shiftTime=now;keyboard();return;
      }
      insert(c);
    };
    dialog.showModal();input.focus();input.select();
  }
  function action(data){
    if(data.go!=null)move(Number(data.go));
    else if(data.menu!=null)toggle();
    else if(data.field!=null)edit(data.field,data.kind);
    else return false;
    return true;
  }
  function select(c=demo,images={}){
    character=c===demo?demo:structuredClone({...c,comments:c.comments??{}});
    blobs=images;labels.clear();move(0);
  }
  if(typeof ResizeObserver!=='undefined')new ResizeObserver(position).observe(root);
  return {render,step,action,select,keys:()=>Array.from(labels.keys())};
}
