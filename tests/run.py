import re,sys
src=open('tests/mock.py').read()
src=src.split("R=[1784")[0]
src=src.replace("['Locales.lua','Loop.lua','MindlessGrind.lua']","['Locales.lua','WhatsNew.lua','Classes.lua','Talents.lua','Learn.lua','Loop.lua','Kills.lua','Symbol.lua','Macros.lua','MindlessGrind.lua']") if "['Locales.lua'" in src else src.replace("'Locales.lua','Loop.lua'","'Locales.lua','WhatsNew.lua','Classes.lua','Talents.lua','Learn.lua','Loop.lua','Kills.lua','Symbol.lua','Macros.lua'")
N={75:'Auto Shot',5019:'Shoot',6673:'Battle Shout',100:'Charge',402927:'Victory Rush',5308:'Execute',1310222:'Spearing Strike',12294:'Mortal Strike',7384:'Overpower',772:'Rend',1240193:'Slam',78:'Heroic Strike',1329555:'Reckless Swings',23881:'Bloodthirst',1680:'Whirlwind',6572:'Revenge',23922:'Shield Slam',2565:'Shield Block',6343:'Thunder Clap',7386:'Sunder Armor',
7294:'Retribution Aura',465:'Devotion Aura',19740:'Blessing of Might',20375:'Seal of Command',20154:'Seal of Righteousness',21084:'Seal of Righteousness',1311649:'Seal of Fury',24275:'Hammer of Wrath',20473:'Holy Shock',20271:'Judgement',679:'Holy Strike',879:'Exorcism',26573:'Consecration',20925:'Holy Shield',
1130:"Hunter's Mark",1978:'Serpent Sting',1293527:'Summon Hawk',3044:'Arcane Shot',2973:'Raptor Strike',19434:'Aimed Shot',1495:'Mongoose Bite',2643:'Multi-Shot',883:'Call Pet',982:'Revive Pet',13165:'Aspect of the Hawk',1317257:'Strider Kick',19306:'Counterattack',
1784:'Stealth',921:'Pick Pocket',8676:'Ambush',1833:'Cheap Shot',703:'Garrote',14251:'Riposte',5171:'Slice and Dice',2098:'Eviscerate',1329283:'Shank',1752:'Sinister Strike',53:'Backstab',1310706:'Mutilate',16511:'Hemorrhage',
1243:'Power Word: Fortitude',588:'Inner Fire',15473:'Shadowform',14914:'Holy Fire',589:'Shadow Word: Pain',8092:'Mind Blast',585:'Smite',2944:'Devouring Plague',15407:'Mind Flay',
324:'Lightning Shield',8017:'Rockbiter Weapon',8024:'Flametongue Weapon',8232:'Windfury Weapon',8050:'Flame Shock',8042:'Earth Shock',403:'Lightning Bolt',17364:'Stormstrike',
1459:'Arcane Intellect',168:'Frost Armor',7302:'Ice Armor',6117:'Mage Armor',2136:'Fire Blast',400574:'Arcane Blast',5143:'Arcane Missiles',116:'Frostbolt',133:'Fireball',11366:'Pyroblast',
697:'Summon Voidwalker',688:'Summon Imp',712:'Summon Succubus',706:'Demon Armor',687:'Demon Skin',172:'Corruption',980:'Bane of Agony',18265:'Siphon Life',689:'Drain Life',686:'Shadow Bolt',348:'Immolate',17962:'Conflagrate',
1126:'Mark of the Wild',467:'Thorns',768:'Cat Form',5487:'Bear Form',9634:'Dire Bear Form',24858:'Moonkin Form',5215:'Prowl',9005:'Pounce',5176:'Wrath',8921:'Moonfire',5570:'Insect Swarm',2912:'Starfire',1822:'Rake',1082:'Claw',22568:'Ferocious Bite',1079:'Rip',1322605:'Shifting Power',407995:'Primal Bite',1328616:'Lacerate',779:'Swipe',6807:'Maul'}
src=re.sub(r"names=\{1784.*?\n","names=NAMES\n",src)
src=src.replace("format=string.format;","format=string.format; UnitLevel=function() return LVL or 60 end GetMaxPlayerLevel=function() return 70 end UnitXP=function() return XP or 0 end UnitXPMax=function() return 1000 end UnitGUID=function(u) return u end IsInGroup=function() return GROUP end GetCursorInfo=function() end BreakUpLargeNumbers=tostring time=function() return NOW end SetItemRef=function() end FREE=20 DUR=50 GetInventoryItemDurability=function(s) if s==5 then return DUR,50 end end GetInventoryItemCount=function() return 500 end PLAYED={} PlaySoundFile=function(x) PLAYED[#PLAYED+1]=x return true end UnitHealth=function() return HP or 100 end UnitHealthMax=function() return 100 end UnitPower=UnitHealth UnitPowerMax=UnitHealthMax C_Container={GetContainerNumFreeSlots=function(b) return b==0 and FREE or 0,0 end,GetContainerNumSlots=function(b) return b==0 and ITEMS and 2 or 0 end,GetContainerItemID=function(_,i) return ITEMS[i] end} GetSpellBaseCooldown=function(id) return CDS and CDS[id] or 0 end CheckInteractDistance=function() return CLOSE end UnitIsUnit=function(a,b) return b=='target' and a=='nameplate1' end UnitIsDead=function(u) return DEADPLATE==u end UnitCanAttack=function(_,u) return (tonumber(u:match('%d+')) or 99)<=(PACK or 1) end UnitAffectingCombat=function() return true end UnitThreatSituation=function() return 3 end ISH=function(id) return not (HEAL and HEAL[id]) end UnitClassification=function() return KINDC or 'normal' end GetWeaponEnchantInfo=function() return IMB or false end C_SpellBook={IsSpellKnown=function(id) return KN[id] or false end}")
src=src.replace("return 1,\"\",\"\",\"\",1,2,DAGGER and 15 or 7 end","return id,\"\",\"\",\"\",1,2,id end").replace("GetItemInfoInstant=function()","GetItemInfoInstant=function(id)").replace("GetInventoryItemID=function() return 1 end","GetInventoryItemID=function(_,s) if s==18 then return WAND and 19 end return DAGGER and 15 or 7 end")
src=src.replace('C_Spell={GetSpellName','C_Spell={IsSpellHarmful=function(id) return ISH(id) end,GetSpellName')
N.update({12292:'Sweeping Strikes',845:'Cleave',13877:'Blade Flurry',421:'Chain Lightning',1449:'Arcane Explosion',120:'Cone of Cold'})
N.update({14278:'Ghostly Strike',1316709:'Death Mark',402174:'Penance',1326079:'Arcane Wrath',401502:'Frostfire Bolt',2948:'Scorch',412758:'Incinerate',1328613:'Predatory Discipline'})
N.update({433:'Food',430:'Drink'})
NAMES=N
src=src.replace('time=os.time ','').replace('C_ActionBar=nil','C_ActionBar={GetActionText=function() return "Mindless" end,GetActionBarPage=function() return 1 end,GetBonusBarOffset=function() return BONUS or 0 end}').replace('IsSpellHarmful=','_=0,IsSpellHarmful=').replace('C_Item={','C_Item={GetItemSpell=function(i) return i==11 and "Food" or i==12 and "Drink" or nil end,GetItemInfo=function() return 1,1,1,1,1 end,')
exec(src)
TR='''
local sp=...
C_ClassTalents={GetActiveConfigID=function() return 1 end}
C_Traits={GetConfigInfo=function() return {treeIDs={9}} end,GetGroupDisplayInfoByTreeID=function() if NOGROUPS then return nil end return {{groupID=1,displayName="T1"},{groupID=2,displayName="T2"},{groupID=3,displayName="T3"}} end,
GetTreeNodes=function() local t={} for i=1,#NODES do t[i]=i end return t end,
GetNodeInfo=function(_,n) local x=NODES[n] return {entryIDs={n},groupIDs={x[1],77},posX=x[1]*5000,currentRank=x[3],activeRank=0,ranksPurchased=x[3]} end,
GetEntryInfo=function(_,e) return {definitionID=e} end,GetDefinitionInfo=function(d) return {spellID=NODES[d][2]} end}'''
CL={'WARRIOR':[6673,100,402927,5308,1310222,12294,7384,772,1240193,78,1329555,23881,1680,6572,23922,2565,6343,7386],
'PALADIN':[7294,465,19740,20375,20154,21084,1311649,24275,20473,20271,679,879,26573,20925],
'HUNTER':[75,1130,1978,3044,2973,19434,1495,2643,883,982,13165,1293527,1317257],
'ROGUE':[1784,921,8676,1833,703,14251,5171,2098,1329283,1752,53,1310706,16511,14278,1316709],
'PRIEST':[5019,1243,588,15473,14914,589,8092,585,2944,15407,402174],'SHAMAN':[324,8017,8024,8232,8050,8042,403,17364],
'MAGE':[5019,1459,168,7302,6117,2136,400574,5143,116,133,11366,1326079,401502,2948],'WARLOCK':[5019,697,688,706,687,172,980,18265,689,686,348,17962,412758],
'DRUID':[1126,467,768,5487,24858,5215,9005,5176,8921,5570,2912,1822,1082,22568,1079,1322605,407995,1328616,779,6807]}
def go(cls,known,tree,talents=(),setup=''):
    L,g,ns=run(cls,known); L.execute(TR+' NODES={}'); 
    an=L.execute('return ...') if 0 else None
    a=ns['Classes'][cls]['anchors']
    nodes=[(t,a[t][i],3 if t==tree and i<3 else (1 if i==0 else 0)) for t in (1,2,3) for i in (1,2,3)]
    nodes+= [(tree,s,1) for s in talents]
    g.NODES=L.table_from([L.table_from(n) for n in nodes]); L.execute(setup+' ev("PLAYER_ENTERING_WORLD") timers() timers()')
    assert ns.Talents.Spec()==tree,(cls,tree,ns.Talents.Spec(),list(ns.Talents.points.values()))
    x=ns.Loop.fight.text; assert len(x)<=255 and 'nil' not in x
    return L,g,ns,x
for cls,k in CL.items():
    for tree in (1,2,3):
        for su in ('WAND=true DAGGER=true','NOGROUPS=true'):
            L,g,ns,x=go(cls,k,tree,(12862,408248) if tree==1 else (),su)
            L.execute('SlashCmdList.MINDLESSGRIND("") EV.scripts.OnUpdate(EV,1) SlashCmdList.MINDLESSGRIND("")')
        print(f'== {cls} {ns.Talents.Name(tree)} ({len(x)})\n{x}')
        if cls in('ROGUE','MAGE','WARLOCK'): print('   [wand/daggers]',go(cls,k,tree,(),'WAND=true DAGGER=true')[3].replace('\n',' | '))
    basic={'WARRIOR':[78],'PALADIN':[20154],'HUNTER':[75,2973],'ROGUE':[1752,2098,1784],'PRIEST':[585],'SHAMAN':[403,8017],'MAGE':[133],'WARLOCK':[686,687],'DRUID':[5176,1126]}[cls]
    L,g,ns=run(cls,basic); L.execute('LVL=1 ev("PLAYER_ENTERING_WORLD") timers() timers()'); print('   lvl1:',ns.Loop.fight.text.replace('\n',' | '))
def steps(cls,tree,seq,setup=''):
    L,g,ns,x=go(cls,CL[cls],tree,(),setup); print('--',cls)
    for conds,aur in seq:
        g.STATE=L.table_from({k:True for k in conds}); g.AURAS=L.table_from([L.table_from({'name':n}) for n in aur]); g.NOW+=5
        print('  ',conds,'->',repr(L.eval('press()')))
steps('DRUID',2,[((),()),((),('Mark of the Wild',)),(('noform',),('Mark of the Wild','Thorns')),((),('Mark of the Wild','Thorns')),(('harm,nodead',),('Mark of the Wild','Thorns'))])
steps('WARLOCK',1,[(('nopet',),()),(('nopet',),()),(('nopet',),()),((),()),(('harm,nodead',),('Demon Armor',))])
steps('SHAMAN',2,[((),()),((),('Lightning Shield',))]); steps('HUNTER',1,[(('nopet',),()),(('@pet,dead',),()),((),()),((),('Aspect of the Hawk',))])
# length of fights
L,g,ns,x=go('HUNTER',CL['HUNTER'],1); print('mark at start:',"Hunter's Mark" in x,'sting:','Serpent Sting' in x)
def kill(sec,kind):
    g.KINDC=kind; g.STATE=L.table_from({'harm,nodead':True}); L.execute('ev("PLAYER_TARGET_CHANGED") ev("PLAYER_REGEN_DISABLED") COMBAT=true tick()'); g.NOW+=sec
    g.STATE=L.table_from({'dead':True,'harm,dead':True}); L.execute('tick() COMBAT=false ev("PLAYER_REGEN_ENABLED") STATE={} tick()')
    f=ns.Loop.fight.text; print('  after %ds %s: avg %.1f mark=%s sting=%s'%(sec,kind,ns.Loop.Expected(kind),"Hunter's Mark" in f,'Serpent Sting' in f))
for t in (5,5,5): kill(t,'normal')
for t in (30,30,30): kill(t,'normal')
kill(6,'normal');kill(4,'normal');kill(4,'normal');kill(4,'normal')
g.KINDC='elite'; g.STATE=L.table_from({'harm,nodead':True}); L.execute('tick()'); print('elite target: mark',"Hunter's Mark" in ns.Loop.fight.text)
# packs and distance
for cls,tree in (('WARRIOR',1),('WARRIOR',2),('PALADIN',3),('HUNTER',1),('ROGUE',2),('MAGE',3),('SHAMAN',1)):
    L,g,ns,x=go(cls,CL[cls]+[12292,845,13877,421,1449,120],tree); g.PACK=3
    for _ in range(3): L.execute('STATE={["harm,nodead"]=true} COMBAT=true tick() COMBAT=false ev("PLAYER_REGEN_ENABLED") STATE={} tick()')
    f=ns.Loop.fight.text; assert len(f)<=255; print('pack %.1f'%ns.Loop.Pack(),cls,f.replace('\n',' | '))
    L.execute('SlashCmdList.MINDLESSGRIND("")'); g.PACK=1
    for _ in range(4): L.execute('STATE={["harm,nodead"]=true} COMBAT=true tick() COMBAT=false ev("PLAYER_REGEN_ENABLED") STATE={} tick()')
    assert ns.Loop.fight.text!=f; print('   back to one:',ns.Loop.fight.text==x)
L,g,ns,x=go('SHAMAN',CL['SHAMAN'],2); g.CLOSE=True; L.execute('tick()'); print('close:', 'Lightning Bolt' in x, 'Lightning Bolt' in ns.Loop.fight.text)
# learning
def fights(L,g,ns,casts,n,sec=9,loop=False):
    for _ in range(n):
        g.KINDC='normal'; g.STATE=L.table_from({'harm,nodead':True}); L.execute('ev("PLAYER_TARGET_CHANGED")')
        L.eval('function(c) ev("UNIT_SPELLCAST_SUCCEEDED","player","x",c) end')(casts[0])
        L.execute('ev("PLAYER_REGEN_DISABLED") COMBAT=true tick()')
        if loop: L.execute('MindlessGrindButton.scripts.PreClick(MindlessGrindButton,"LeftButton")')
        for c in casts[1:]: L.eval('function(c) ev("UNIT_SPELLCAST_SUCCEEDED","player","x",c) end')(c)
        g.NOW+=sec; g.STATE=L.table_from({'dead':True,'harm,dead':True}); L.execute('tick() COMBAT=false ev("PLAYER_REGEN_ENABLED")')
def learn(cls,tree,casts,cds,setup=''):
    L,g,ns,x=go(cls,CL[cls],tree,(),setup+' HEAL={[5185]=true}'); g.CDS=L.table_from(cds); L.execute('MindlessGrindDB.learned=true')
    fights(L,g,ns,casts,9); L.execute('ev("SPELLS_CHANGED") timers()'); assert ns.Loop.fight.text.count('\n')>2 and not ns.Learn.Ready()
    fights(L,g,ns,casts,3); fights(L,g,ns,casts,4,7,True); g.STATE=L.table_from({}); L.execute('ev("SPELLS_CHANGED") timers() SlashCmdList.MINDLESSGRIND("")')
    f=ns.Loop.fight.text; assert len(f)<=255; print('learned',cls,ns.Learn.Stats(),f.replace('\n',' | '))
learn('HUNTER',1,[1978,2643,3044,75,2643],{2643:10000,3044:6000})
learn('MAGE',3,[116,116,2136,116,116],{2136:8000},'WAND=true')
learn('ROGUE',2,[1833,1752,1752,2098,1752,1752,2098],{})
learn('DRUID',2,[1822,1082,1082,1082,22568],{})
learn('DRUID',1,[2912,8921,5176,5176,5176,5185],{})
learn('WARRIOR',1,[100,772,12294,78,7384,12294,78],{100:15000,12294:6000,7384:5000})
# kills by hand that were missed
CAST='ev("UNIT_SPELLCAST_SUCCEEDED","player","x",%d)'; LIVE='STATE={["harm,nodead"]=true}'; DEAD='STATE={dead=true,["harm,dead"]=true} tick()'
L,g,ns,x=go('HUNTER',CL['HUNTER'],1); n=lambda:(ns.Learn.Stats()[0],ns.Learn.Stats()[2])
L.execute('KINDC="normal" '+LIVE+' ev("PLAYER_TARGET_CHANGED") '+CAST%3044+DEAD); assert n()==(1,0),n()            # one hit, never seen in combat
L.execute('tick() '+CAST%3044+' tick()'); assert n()==(1,0),n()                                                       # the corpse does not count again
L.execute('STATE={dead=true} ev("PLAYER_TARGET_CHANGED") '+CAST%3044+' tick()'); assert n()==(1,0),n()               # a foreign corpse
L.execute(LIVE+' ev("PLAYER_TARGET_CHANGED") COMBAT=true tick() '+CAST%3044+' DEADPLATE="nameplate1" ev("PLAYER_TARGET_CHANGED") DEADPLATE=nil tick()'); assert n()==(2,0),n() # next enemy taken at once
L.execute(CAST%3044+' ev("UNIT_SPELLCAST_FAILED","player","x",3044) ev("UNIT_SPELLCAST_FAILED","player","x",1978) tick() '+DEAD+' COMBAT=false'); assert n()==(3,0),n() # own keys failing
L.execute('KINDC="trivial" '+LIVE+' ev("PLAYER_TARGET_CHANGED") COMBAT=true tick() '+CAST%3044+DEAD+' COMBAT=false'); assert n()==(4,0),n()
L.execute('STATE={["harm,nodead"]=true} ev("PLAYER_TARGET_CHANGED") tick() ev("UNIT_SPELLCAST_FAILED","player","x",1130) COMBAT=true tick() '+CAST%3044+DEAD+' COMBAT=false'); assert n()==(5,0),n()
print('missed kills: OK',ns.Learn.last)
# kills, streaks and goals
L,g,ns,x=go('HUNTER',CL['HUNTER'],1); K=ns.Kills; S='MindlessGrindSymbol'
def die(party=1,target=True,xp=True,combat=True):
    g.STATE=L.table_from({'harm,nodead':True}); L.execute('ev("PLAYER_TARGET_CHANGED") COMBAT=true tick()'); g.NOW+=3
    for _ in range(party): L.eval('function(k) k("party") end')(K.Report)
    if target: L.execute(DEAD)
    if xp: L.eval('function(k) k("xp") end')(K.Report)
    L.execute('COMBAT=false STATE={} tick()'); g.NOW+=2; L.execute('tick()')
die(); assert (K.counted,K.streak)==(1,1),(K.counted,K.streak)
die(party=3); assert K.counted==4                      # three at once, seen by three witnesses
die(party=0,xp=False); assert K.counted==5             # only the target
die(party=0,target=False); assert K.streak==6          # only the experience
assert g.PLAYED[1].endswith('k01.ogg') and g.PLAYED[6].endswith('k06.ogg')
for _ in range(10): die()
assert g.PLAYED[16].endswith('k13.ogg') and g.MindlessGrindDB.kills.best==16
L.execute('COMBAT=true tick()'); g.NOW+=100; L.execute('tick()'); assert K.streak==16   # fights stop the clock
L.execute('COMBAT=false tick()'); g.NOW+=31; L.execute('tick()'); assert K.streak==0 and g.MindlessGrindDB.kills.total==16
for _ in range(14): die()
L.execute('TIMERS={}'); die(); L.execute('timers()'); print('streaks: OK', g.MindlessGrindDB.kills.best)
LOG=[]; g.print=lambda *a: LOG.append(a[0])
L.execute('SlashCmdList.MINDLESSGRIND("receipt") SlashCmdList.MINDLESSGRIND("test") SlashCmdList.MINDLESSGRIND("")'); g.MindlessGrindDB.kills.total=99; die(); assert 'Thumb Warmer' in LOG[-1]
n0=len(LOG); g.NOW+=299-4; L.execute('tick()'); assert len(LOG)==n0; g.NOW+=10; L.execute('tick() tick()'); assert len(LOG)==n0+1 and 'receipt' in LOG[-1],LOG[n0:]
L.execute('SlashCmdList.MINDLESSGRIND("receipt")'); print('receipt: OK',LOG[-1])
# the macro: nowhere, on the bar, on the wrong page, deleted, hidden symbol
L,g,ns,x=go('ROGUE',CL['ROGUE'],2); F=ns.Symbol.frame; notes=lambda: F.note.said if F.note.shown else None
g.STATE=L.table_from({}); L.execute('timers() timers() tick()'); assert F.shown and 'Click to get' in notes(),notes()
L.execute('ONSLOT=3 ev("ACTIONBAR_SLOT_CHANGED",3) timers() tick()'); assert notes() is None and not F.shown
L.execute('BONUS=1 ev("UPDATE_BONUS_ACTIONBAR") timers() tick()'); assert 'bar page' in notes()
L.execute('BONUS=0 ev("UPDATE_BONUS_ACTIONBAR") timers() tick() press() tick()'); assert F.shown
g.NOW+=4; L.execute('tick()'); assert F.shown; g.NOW+=3; L.execute('tick()'); assert not F.shown
L.execute('MACROS={} ev("UPDATE_MACROS") timers() tick()'); assert len(list(g.MACROS))==1
L.execute('MindlessGrindDB.hideOnBar=true ev("UPDATE_MACROS") timers() press() tick()'); assert not F.shown
L.execute('ONSLOT=nil ev("ACTIONBAR_SLOT_CHANGED",3) timers() tick()'); assert F.shown
L.execute('ONSLOT=3 MindlessGrindDB.hideOnBar=false FREE=1 DUR=5 C_Container.GetContainerNumSlots=function() return 16 end ev("ACTIONBAR_SLOT_CHANGED",3) ev("BAG_UPDATE_DELAYED") timers() press() tick()'); assert 'vendor' in notes()
L.execute('COMBAT=true tick()'); assert notes() is None; L.execute('COMBAT=false ONSLOT=nil ev("ACTIONBAR_SLOT_CHANGED",3) timers() tick()')
L.execute('CreateMacro=function() end MACROS={} ev("UPDATE_MACROS") timers() EV.scripts.OnUpdate(EV,1)'); assert 'No free macro' in notes()
print('symbol: OK')
# pockets: only where junkboxes drop
L,g,ns,x=go('ROGUE',CL['ROGUE'],2); g.STATE=L.table_from({'stealth':True,'harm,nodead':True})
L.execute('UnitLevel=function(u) return u=="target" and MOB or 60 end ev("PLAYER_TARGET_CHANGED")')
def step(mob,mode='boxes',hidden=True):
    g.MOB=mob; g.MindlessGrindDB.sneak=mode; g.STATE=L.table_from({'stealth':hidden,'harm,nodead':bool(mob)}); g.NOW+=3; return ns.Loop.Decide()[0]
assert [step(m) for m in (5,19,20,45,-1)]==['opener','opener','pocket','pocket','pocket']
assert [step(m,hidden=False) for m in (0,5,20)]==['target','fight','stealth'],[step(m,hidden=False) for m in (0,5,20)]
assert step(5,'always')=='pocket' and step(5,'always',False)=='stealth' and step(0,'always',False)=='stealth'
assert step(30,'off',False)=='fight' and step(30,'off')=='opener'
L.execute('SlashCmdList.MINDLESSGRIND("stealth")'); assert g.MindlessGrindDB.sneak=='boxes'
L.execute('SlashCmdList.MINDLESSGRIND("stealth")'); assert g.MindlessGrindDB.sneak=='off'; print('stealth: OK')
# helpful macros: every one of every class
import glob
SID=set(int(x) for x in re.findall(r'\b\d{2,7}\b',open('Macros.lua').read()))
for i in SID: N.setdefault(i,'Spell%d'%i)
for cls in CL:
    allm=[i for i in SID if i not in(180,255,120,6948)]
    L,g,ns=run(cls,CL[cls]+allm); L.execute(TR+' NODES={} ev("PLAYER_ENTERING_WORLD") timers() timers() SlashCmdList.MINDLESSGRIND("macros")')
    M=ns.Macros; groups,later=M.List(); assert later==0,(cls,later); keys=[]
    for grp in groups.values():
        for m in list(grp.values())[2:]:
            assert len(m.name)<=16 and len(m.text)<=255 and not re.search('[{}<>]',m.text+m.tip),(m.name,m.text); keys.append(m.key); print('  ',cls,m.title,'|',m.tip,'|',m.text.replace('\n',' / '))
    assert len(set(keys))==len(keys)
    n=len(list(g.MACROS)); M.MakeAll(); M.MakeAll(); assert len(list(g.MACROS))==n+len(keys)
    M.Take(list(groups[1].values())[2]); assert g.CURSOR>120
    L,g,ns=run(cls,[]); L.execute('ev("PLAYER_ENTERING_WORLD") timers() timers() SlashCmdList.MINDLESSGRIND("macros")'); assert len(list(ns.Macros.List()[0]))==0
L,g,ns=run('SHAMAN',[8071,3599]); L.execute('ev("PLAYER_ENTERING_WORLD") timers() timers()'); M=ns.Macros; M.MakeAll()
body=lambda:[m[2] for m in g.MACROS.values() if m[1]=='MG totems'][0]
old=body(); g.KN[8075]=True; L.execute('ev("SPELLS_CHANGED") timers()'); assert body()!=old and 'Spell8075' in body()
L.execute('for _,m in ipairs(MACROS) do if m[1]=="MG totems" then m[2]="/mine" end end KN[8512]=true ev("SPELLS_CHANGED") timers()'); assert body()=='/mine'
n=len(list(g.MACROS)); g.COMBAT=True; M.MakeAll(); g.COMBAT=False; assert len(list(g.MACROS))==n; print('macros: OK')
# updated with /reload only: the new file is missing
full=src; exec(src.replace("'Macros.lua',",""))
L,g,ns=run('ROGUE',CL['ROGUE']); assert ns.Macros is None
L.execute('ev("PLAYER_ENTERING_WORLD") timers() timers() SlashCmdList.MINDLESSGRIND("macros") EV.scripts.OnUpdate(EV,1)'); exec(full); print('without Macros.lua: OK')
# a macro that is too long gives up lines and builders, never the finisher
def rogue(points,snd,pack,extra=()):
    L,g,ns=run('ROGUE',[1752,2098,5171,14251,13877,*extra]); g.MindlessGrindDB.points=points; g.MindlessGrindDB.spells[5171]=snd
    L.execute('ev("PLAYER_ENTERING_WORLD") timers() timers() MindlessGrindDB.fights["P - R"]={pack=%s}'%pack); ns.Loop.Build(); return ns.Loop.fight.text
for points in range(1,6):
    for snd in (False,True):
        for pack in (1,3):
            for extra in ((),(1329283,)):
                f=rogue(points,snd,pack,extra); assert len(f)<=255 and 'Eviscerate' in f and ('Slice and Dice' in f)==snd and f.endswith('/cast Sinister Strike'),(points,snd,pack,f)
assert rogue(5,False,3).count('Sinister Strike')==6 and 'Riposte' in rogue(5,False,3); print('long macro: OK')
# the chosen tree belongs to one character
L,g,ns=run('HUNTER',CL['HUNTER']); T=ns.Talents; T.Choose(2); assert T.Spec()==2
g.UnitName=lambda *a:'Other'; assert T.Choice()=='auto' and T.Spec()==1
g.UnitName=lambda *a:'P'; assert T.Choice()==2; T.Choose('auto'); assert T.Choice()=='auto'
def old(fights):
    g.MindlessGrindDB=L.eval('{spec=2,fights=%s}'%fights); L.execute('ev("PLAYER_LOGIN")'); assert g.MindlessGrindDB.spec is None; return ns.Talents.Choice()
assert old('{["P - R"]={}}')==2 and old('{}')==2 and old('{["P - R"]={},["Other - R"]={}}')=='auto'; print('tree per character: OK')
# learned from fights with one cast each: something is left to press again
def once(cls,tree,own,setup=''):
    L,g,ns,x=go(cls,CL[cls],tree,(),setup); L.execute('MindlessGrindDB.learned=true MindlessGrindDB.learn["P - R"]={[%d]={own={n=20,time=100,s={%s}},loop={n=0,time=0}}}'%(tree,own))
    ns.Loop.Build(); return ns.Loop.fight.text.split('\n')
assert once('MAGE',3,'[116]={20,20,20}')[-1]=='/cast Frostbolt'
assert once('WARLOCK',2,'[172]={20,20,20},[686]={22,20,40}')[-1]=='/cast Shadow Bolt'
f=once('MAGE',3,'[116]={20,20,20}','WAND=true'); assert '!Shoot' in f[-1] and '/cast Frostbolt' not in f
assert '/cast Lightning Bolt' not in once('SHAMAN',2,'[403]={20,20,20}'); print('learned filler: OK')
# /reload in combat: the key has its macro from the login on, with and without the macro there
L,g,ns=run('ROGUE',[1752,2098]); A=g.MindlessGrindButton.attr; assert A.macro1 is None and 'Eviscerate' in A.macrotext1
L.execute('MACROS={{"Mindless","/fight"}} ev("PLAYER_LOGIN") COMBAT=true ev("PLAYER_ENTERING_WORLD") timers() timers() tick()')
A=g.MindlessGrindButton.attr; assert A.macro1==121 and A.macrotext1 is None and g.MACROS[1][2]=='/fight'; print('reload in combat: OK')
# the macro window is open when a fight starts
L,g,ns=run('ROGUE',[1752,2098]); L.execute('ev("PLAYER_ENTERING_WORLD") timers() timers() tick() MacroFrame=NEW() tick()'); assert 'castsequence' not in g.MACROS[1][2]
L.execute('ev("PLAYER_REGEN_DISABLED") COMBAT=true tick()'); assert g.MACROS[1][2]==ns.Loop.fight.text and 'castsequence' in g.MACROS[1][2]; print('macro window: OK')
# nothing is made before the macros came from the server
L,g,ns=run('ROGUE',[1752,2098]); g.print=lambda *a: LOG.append(a[0]); n0=len(LOG)
L.execute('D={} C_Timer.After=function(d,f) D[#D+1]={NOW+d,f} end until_=function(t) NOW=t for i=1,99 do local x for k,v in ipairs(D) do if v[1]<=t and (not x or v[1]<D[x][1]) then x=k end end if not x then return end table.remove(D,x)[2]() end end T0=NOW')
L.execute('ev("SPELLS_CHANGED") ev("PLAYER_ENTERING_WORLD") until_(T0+2)'); assert len(list(g.MACROS))==0 and len(LOG)==n0
L.execute('SlashCmdList.MINDLESSGRIND("macro")'); assert len(list(g.MACROS))==0 and 'still loading' in LOG[-1]
L.execute('MACROS={{"Mindless","/old"}} ev("UPDATE_MACROS") until_(T0+9) tick()'); assert len(list(g.MACROS))==1 and g.MACROS[1][2]!='/old'
L.execute('MACROS={} ev("UPDATE_MACROS") until_(T0+12)'); assert len(list(g.MACROS))==1; print('late macros: OK')
# found in the code review of January 2027
def check(name,ok): print(('ok   ' if ok else 'FAIL ')+name); BAD.extend([] if ok else [name])
BAD=[]
L,g,ns,x=go('DRUID',CL['DRUID'],2) # the build chosen by hand belongs to one character
ns.Talents.Choose(1); mine=ns.Talents.Spec(); L.execute('UnitName=function() return "Q" end'); check('chosen build per character',mine==1 and ns.Talents.Spec()==2)
L,g,ns,x=go('DRUID',CL['DRUID'],2) # the settings window follows form and new spells
L.execute('WINS=0'); L.eval('function(ui) local o=ui.CreateWindow ui.CreateWindow=function(...) WINS=WINS+1 return o(...) end end')(ns.UI)
toggle='SlashCmdList.MINDLESSGRIND("") SlashCmdList.MINDLESSGRIND("")'
L.execute(toggle+toggle); check('window kept while nothing changed',g.WINS==1)
g.MindlessGrindDB.form='bear'; L.execute('ev("SPELLS_CHANGED") timers() '+toggle); check('window follows the form',g.WINS==2)
L,g,ns,x=go('DRUID',[i for i in CL['DRUID'] if i!=1822],2); L.execute('WINS=0'); L.eval('function(ui) local o=ui.CreateWindow ui.CreateWindow=function(...) WINS=WINS+1 return o(...) end end')(ns.UI)
L.execute(toggle); g.KN[1822]=True; L.execute('ev("SPELLS_CHANGED") timers() '+toggle); check('window follows a new spell',g.WINS==2)
L,g,ns,x=go('HUNTER',CL['HUNTER'],1); K=ns.Kills # experience per kill when several die within a second
xpf=L.eval('function(v) XP=v for _,f in ipairs(ALL) do if f.scripts.OnEvent and f~=EV then pcall(f.scripts.OnEvent,f,"PLAYER_XP_UPDATE") end end end')
xpf(200); g.NOW+=5; SAID=[]; L.eval('function(s,f) s.Note=f end')(ns.Symbol,lambda t,*a: SAID.append(t)); L.execute('timers()')
for v in (300,400,500): K.Report('target'); xpf(v); L.execute('timers()'); g.NOW+=0.4
check('kills to level after a pack %s'%SAID,SAID==['5 kills to level'])
L,g,ns,x=go('HUNTER',CL['HUNTER'],1) # a new rank of a spell outside the class list stays one spell
g.SN[900001]=g.SN[900002]='Volley'; L.execute(LIVE+' ev("PLAYER_TARGET_CHANGED") '+CAST%900001+DEAD+' ev("SPELLS_CHANGED") timers() '+LIVE+' ev("PLAYER_TARGET_CHANGED") '+CAST%900002+DEAD)
own=list(g.MindlessGrindDB.learn['P - R'][1].own.s.keys()); check('ranks learned as one spell',own==[900001])
L,g,ns,x=go('HUNTER',CL['HUNTER'],1) # one press takes the next enemy and kills it with one hit
L.execute(LIVE+' COMBAT=true ns=nil press() ev("PLAYER_TARGET_CHANGED") '+CAST%3044+DEAD); check('one-hit kill counts for the button',(ns.Learn.Stats()[0],ns.Learn.Stats()[2])==(0,1))
L.execute('NOW=NOW+3 '+LIVE+' ev("PLAYER_TARGET_CHANGED") '+CAST%3044+DEAD); check('next one by hand',ns.Learn.Stats()[0]==1)
L,g,ns=run('HUNTER',CL['HUNTER']); L.execute('ev("SPELLS_CHANGED") timers()'); early=len(list(g.MACROS)) # macros are not there before the world is
L.execute('ev("PLAYER_ENTERING_WORLD") timers()'); check('no macro before the world is there',early==0 and len(list(g.MACROS))==1)
LOG=[]; L,g,ns=run('HUNTER',CL['HUNTER']); g.print=lambda *a: LOG.append(a[0]); ns.Loop.ready=True; L.execute('CreateMacro=function() end SlashCmdList.MINDLESSGRIND("macro")'); check('full macro slots told once',len(LOG)==1 and 'slots are taken' in LOG[0])
L,g,ns,x=go('HUNTER',CL['HUNTER'],1); L.execute('TIMERS={}'); g.MindlessGrindDB.streaks=False; ns.Kills.streak=4; L.execute('SlashCmdList.MINDLESSGRIND("test") timers()'); check('test leaves no streak when streaks are off',ns.Symbol.frame.streak.txt=='')
# warrior: Charge, then Rend once per enemy, and no waiting for Battle Shout
for tree in (1,2,3):
    L,g,ns,x=go('WARRIOR',CL['WARRIOR'],tree); ls=x.split('\n'); i=[k for k,l in enumerate(ls) if 'Charge' in l][0]
    check('warrior %d: Charge, then Rend once'%tree,ls[i]=='/cast [nocombat] Charge' and ls[i+1]=='/castsequence [harm,nodead] reset=target Rend, null' and x.count('Rend')-ls[0].count('Rend')==1)
def shout(usable):
    L,g,ns,x=go('WARRIOR',CL['WARRIOR'],1); L.execute('USABLE=%s C_Spell.IsSpellUsable=function() return USABLE end STATE={["harm,nodead"]=true} AURAS={}'%usable)
    out=[]
    for _ in range(3): out.append('Battle Shout' in str(L.eval('press()'))); g.NOW+=2
    return out
check('no shout without rage',shout('false')==[False]*3); check('shout with rage',shout('true')[0]); check('rage hidden: one try',shout('nil')==[True,False,False])
L,g,ns,x=go('WARRIOR',CL['WARRIOR'],1); g.MindlessGrindDB.fights['P - R']=L.table_from({'normal':7.98}); ns.Loop.Build(); check('Rend in fights of 8 seconds','Rend' in ns.Loop.fight.text)
L,g,ns,x=go('WARRIOR',CL['WARRIOR'],1); g.MindlessGrindDB.learned=True; fights(L,g,ns,[100,772,78,772,78,772],12); L.execute('STATE={} ev("SPELLS_CHANGED") timers()')
f=ns.Loop.fight.text; check('learned Rend once per enemy',ns.Learn.Ready() and 'target Rend, null' in f and '/cast Rend' not in f)
# the icon follows the fight
def hit(i): L.execute('ev("UNIT_SPELLCAST_SUCCEEDED","player","x",%d)'%i); g.NOW+=1.5
L,g,ns=run('WARRIOR',[78,100,772,6673]); L.execute('DRAWN={} SetMacroSpell=function(i,n) DRAWN[#DRAWN+1]=n end ev("PLAYER_ENTERING_WORLD") timers() timers() AURAS={{name="Battle Shout"}} CDS={[100]=15000} STATE={["harm,nodead"]=true} ev("PLAYER_TARGET_CHANGED") tick()')
check('fixed icon is not Rend','#showtooltip Heroic Strike' in ns.Loop.fight.text)
seen=[ns.Loop.Next()]; hit(100); L.execute('COMBAT=true tick()'); seen.append(ns.Loop.Next()); hit(772); L.execute('tick()'); seen.append(ns.Loop.Next()); hit(78); seen.append(ns.Loop.Next())
check('icon: Charge, Rend, Heroic Strike %s'%seen,seen==[100,772,78,78]); check('drawn on the macro in combat',list(g.DRAWN.values())[-1]=='Heroic Strike')
L.execute('ev("PLAYER_TARGET_CHANGED") tick()'); check('next enemy: Rend again',ns.Loop.Next()==772)
L,g,ns,x=go('MAGE',CL['MAGE'],1); check('arcane: blasts, then missiles','Arcane Blast, Arcane Blast, Arcane Missiles' in x)
L.execute('COMBAT=true CDS={[1326079]=9000,[2136]=8000}'); seen=[]
for i in (1326079,2136,400574,400574,5143): seen.append(ns.Loop.Next()); hit(i)
check('icon follows a sequence %s'%seen,seen==[1326079,2136,400574,400574,5143])
L,g,ns,x=go('ROGUE',CL['ROGUE'],3); check('subtlety: Death Mark','Death Mark' in x); L.execute('CDS={[1316709]=60000}'); ns.Loop.Build(); check('not with a cooldown','Eviscerate' in ns.Loop.fight.text and 'Death Mark' not in ns.Loop.fight.text)
L,g,ns,x=go('WARLOCK',CL['WARLOCK'],3); check('destruction: Conflagrate last','Immolate, Incinerate, Incinerate, Incinerate, Conflagrate' in x)
L,g,ns,x=go('PRIEST',CL['PRIEST'],1,(),'WAND=true'); check('discipline: Penance and wand','/cast Penance' in x and '/cast Smite' not in x and 'Shoot' in x)
assert not BAD,BAD; print('review: OK')
# build switch live
L,g,ns,x=go('DRUID',CL['DRUID'],2); L.execute('SlashCmdList.MINDLESSGRIND("")')
a=ns.Classes.DRUID.anchors; g.NODES=L.table_from([L.table_from(n) for n in [(1,a[1][1],5),(2,a[2][1],1),(3,a[3][1],0)]])
L.execute('ev("TRAIT_CONFIG_UPDATED") timers() timers()'); print('after respec:',ns.Talents.Name(ns.Talents.Spec()),ns.Loop.fight.text.replace('\n',' | '))
L.execute('MindlessGrindDB.specs["P - R"]=3'); L.execute('ev("SPELLS_CHANGED") timers()'); print(ns.Talents.Spec(),'OK')
