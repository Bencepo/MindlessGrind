import sys
from lupa import lua51
B='Libs/' # run from the repo folder
def run(cls, known, level=''):
    L=lua51.LuaRuntime(unpack_returned_tuples=True)
    L.execute(r'''
unpack=unpack; wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
format=string.format; strsplit=function(s,x) return x end; strtrim=function(s) return (s:gsub("^%s*(.-)%s*$","%1")) end
tinsert=table.insert tremove=table.remove floor=math.floor max=math.max min=math.min strmatch=string.match strfind=string.find gsub=string.gsub
ALL={}
local num={GetWidth=100,GetHeight=20,GetStringWidth=50,GetStringHeight=12,GetUnboundedStringWidth=50,GetFrameLevel=1,GetScale=1,GetEffectiveScale=1,GetLeft=100,GetRight=200,GetTop=200,GetBottom=100,GetNumLines=1,GetVerticalScroll=0,GetVerticalScrollRange=0,GetAlpha=1,GetValue=1}
local F={}
local mt={__index=function(t,k) local v=F[k] if v~=nil then return v end if type(k)=="string" and k:match("^[A-Z]") and not k:match("Mixin") then
  if num[k] then return function() return num[k] end end return function() end end end}
function NEW() local f=setmetatable({scripts={},attr={},shown=true},mt) ALL[#ALL+1]=f return f end
for _,k in ipairs{"CreateTexture","CreateFontString","CreateMaskTexture","CreateAnimationGroup","CreateAnimation","GetHighlightTexture","GetPushedTexture","GetNormalTexture","GetThumbTexture","GetFontObject"} do F[k]=function() return NEW() end end
F.SetScript=function(f,k,fn) f.scripts[k]=fn end F.HookScript=function(f,k,fn) local o=f.scripts[k] f.scripts[k]=function(...) if o then o(...) end fn(...) end end
F.GetScript=function(f,k) return f.scripts[k] end
F.SetAttribute=function(f,k,v) assert(not COMBAT,"attr in combat") f.attr[k]=v end F.GetAttribute=function(f,k) return f.attr[k] end
F.Show=function(f) local w=f.shown f.shown=true if not w and f.scripts.OnShow then f.scripts.OnShow(f) end end F.Hide=function(f) f.shown=false end
F.SetShown=function(f,v) if v then f:Show() else f:Hide() end end F.IsShown=function(f) return f.shown end F.IsVisible=F.IsShown
F.SetText=function(f,t) f.txt=t end F.GetText=function(f) return f.txt end F.GetPoint=function() return "CENTER",nil,"CENTER",0,0 end
F.GetFont=function() return "x",12,"" end F.GetChildren=function() end F.GetRegions=function() end F.GetTextColor=function() return 1,1,1,1 end F.GetCenter=function() return 1,1 end F.GetVertexColor=F.GetTextColor F.GetSize=function() return 100,20 end
UIParent=NEW() GameTooltip=NEW() UISpecialFrames={} EVENTS={}
CreateFrame=function(ty,n,p) local f=NEW() if n then _G[n]=f end return f end
EventRegistry={RegisterCallback=function() end} hooksecurefunc=function() end geterrorhandler=function() return function() end end seterrorhandler=function() end
NOW=100 GetTime=function() return NOW end time=os.time date=os.date
InCombatLockdown=function() return COMBAT end
STATE={} SecureCmdOptionParse=function(s) local c=s:match("%[(.-)%]") return STATE[c] and "1" or "0" end
C_Timer={After=function(d,fn) TIMERS=TIMERS or {} TIMERS[#TIMERS+1]=fn end,NewTicker=function() return NEW() end}
GetLocale=function() return "enUS" end GetRealmName=function() return "R" end UnitName=function() return "P" end
CopyTable=function(t) local r={} for k,v in pairs(t) do r[k]=v end return r end
UnitClass=function() return CLS,CLS end UnitIsDeadOrGhost=function() end IsMounted=function() return MOUNT end UnitOnTaxi=function() end UnitCastingInfo=function() end UnitChannelInfo=function() end
UnitCreatureType=function() return "X",KIND or 7 end
C_Spell={GetSpellName=function(id) return SN[id] end,GetSpellInfo=function(n) for id,v in pairs(SN) do if v==n and KN[id] then return {spellID=id} end end end,IsSpellInRange=function() return RANGE end,GetSpellTexture=function() return 1 end}
IsPlayerSpell=function(id) return KN[id] or false end
C_UnitAuras={GetAuraDataByIndex=function(_,i) return AURAS and AURAS[i] end}
GetInventoryItemID=function() return 1 end C_Item={GetItemInfoInstant=function() return 1,"","","",1,2,DAGGER and 15 or 7 end}
MACROS={} GetNumMacros=function() return 0,#MACROS end GetMacroInfo=function(i) local m=MACROS[i-120] if m then return m[1],1,m[2] end end
CreateMacro=function(n,i,b,c) assert(c) MACROS[#MACROS+1]={n,b} return 120+#MACROS end EditMacro=function(i,n,_,b) MACROS[i-120][2]=b end GetMacroSpell=function() end hooksecurefunc=function(a,b,c) if a=='UseAction' then local o=UseAction UseAction=function(...) o(...) b(...) end end end UseAction=function() end GetActionInfo=function(s) if s==ONSLOT then return 'macro',1 end end GetActionText=function() return 'Mindless' end PickupMacro=function(i) CURSOR=i end C_ActionBar=nil
GetBindingKey=function(c) if c=='MULTIACTIONBAR1BUTTON2' then return 'E' end return BOUND end GetBindingAction=function() return "" end SetBinding=function() end SetBindingClick=function(k) BOUND=k end SaveBindings=function() end GetCurrentBindingSet=function() return 1 end
IsAltKeyDown=function() end IsControlKeyDown=IsAltKeyDown IsShiftKeyDown=IsAltKeyDown
GetSubZoneText=function() return "Spot" end GetZoneText=GetSubZoneText SlashCmdList={} C_CVar={GetCVar=function() return "1" end,SetCVar=function() end} C_AddOns={GetAddOnMetadata=function() return "0.1.0" end}
Settings=nil SOUNDKIT={} PlaySound=function() end GetBuildInfo=function() return "1","1","1",16001 end CreateColor=function() return {} end GetPhysicalScreenSize=function() return 1920,1080 end GetScreenWidth=function() return 1920 end GetScreenHeight=function() return 1080 end GameTooltip_Hide=function() end
ERR_ALREADY_PICKPOCKETED="picked" SPELL_FAILED_TARGET_NO_POCKETS="nopock" SPELL_FAILED_NOT_BEHIND="behind"
bit={band=function() return 0 end}
''')
    g=L.globals(); g.CLS=cls
    ns=L.table()
    names={1784:'Stealth',921:'Pick Pocket',8676:'Ambush',703:'Garrote',1833:'Cheap Shot',1752:'Sinister Strike',53:'Backstab',16511:'Hemorrhage',2098:'Eviscerate',5171:'Slice and Dice',14251:'Riposte',75:'Auto Shot',1130:"Hunter's Mark",1978:'Serpent Sting',3044:'Arcane Shot',19434:'Aimed Shot',2643:'Multi-Shot',2973:'Raptor Strike',1495:'Mongoose Bite',883:'Call Pet',982:'Revive Pet',136:'Mend Pet',13165:'Aspect of the Hawk'}
    g.SN=L.table_from(names); g.KN=L.table_from({k:True for k in known})
    ld=L.eval('function(src,name,ns) local f,e=loadstring(src,name) if not f then error(e) end return f("MindlessGrind",ns) end')
    for f in [B+'LibStub/LibStub.lua',B+'BencepoUI/BencepoUI.lua','Locales.lua','Loop.lua','MindlessGrind.lua']:
        ld(open(f,encoding='utf8').read(),'@'+f,ns)
    L.execute('''
EV=nil for _,f in ipairs(ALL) do if f.scripts.OnEvent then EV=f end end
ev=function(...) EV.scripts.OnEvent(EV,...) end
timers=function() local t=TIMERS or {} TIMERS={} for _,f in ipairs(t) do f() end end
tick=function() EV.scripts.OnUpdate(EV,1) return MACROS[1][2] end
press=function() NOW=NOW+0.3 local b=MindlessGrindButton b.scripts.PreClick(b,"LeftButton") return b.attr.macrotext1 or (b.attr.macro1 and "FIGHT "..b.attr.macro1) end
ev("PLAYER_LOGIN")''')
    return L,g,ns
def st(g,L,*c): g.STATE=L.table_from({k:True for k in c})
R=[1784,921,8676,703,1833,1752,2098,5171,14251]
L,g,ns=run('ROGUE',R); L.execute('ev("PLAYER_ENTERING_WORLD") timers()'); P=g.press
def show(t,x): print(f'{t:28}',repr(x))
print(ns.Loop.fight.text, len(ns.Loop.fight.text))
st(g,L); show('unstealthed',P())
st(g,L,'stealth'); show('no target',P())
st(g,L,'stealth','harm,nodead'); L.execute('ev("PLAYER_TARGET_CHANGED")')
g.RANGE=False; [P() for _ in range(9)]; show('pocket out of range',P())
g.RANGE=True; show('pocket',P()); L.execute('ev("UNIT_SPELLCAST_SUCCEEDED","player","x",921)'); show('loot wait',P()); g.NOW=g.NOW+1
show('opener',P()); g.DAGGER=True; show('opener dagger',P()); L.execute('ev("UI_ERROR_MESSAGE",1,"behind")'); show('not behind',P())
L.execute('ev("PLAYER_TARGET_CHANGED")'); g.KIND=1; show('beast skips pocket',P()); [P() for _ in range(4)]; show('opener gives up',P())
g.KIND=7; L.execute('ev("PLAYER_TARGET_CHANGED")'); P(); L.execute('ev("UI_ERROR_MESSAGE",1,"picked")'); show('already picked',P())
L.execute('ev("PLAYER_REGEN_DISABLED")'); g.COMBAT=True; show('combat',P()); g.COMBAT=False; L.execute('ev("PLAYER_REGEN_ENABLED")'); show('loot pause',P()); g.NOW=g.NOW+9; st(g,L); show('again',P())
L.execute('SlashCmdList.MINDLESSGRIND("") for _,f in ipairs(ALL) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,1) end end SlashCmdList.MINDLESSGRIND("hide") SlashCmdList.MINDLESSGRIND("show") ns=nil'); L.execute('timers()')
print('macros',len(list(g.MACROS)))
# the macro alone, no key
L,g,ns=run('ROGUE',R); L.execute('ev("PLAYER_ENTERING_WORLD") timers() ONSLOT=62 ev("ACTIONBAR_SLOT_CHANGED",62) timers()'); T=g.tick
print('--- macro on the bar')
st(g,L); show('stealth',T()); show('key label',g.MindlessGrindButton.key.txt)
st(g,L,'stealth'); show('target',T()); st(g,L,'stealth','harm,nodead'); g.RANGE=True; show('pocket',T())
for i in range(3): L.execute('UseAction(62)'); g.NOW=g.NOW+1
show('pocket gives up',T()); L.execute('ev("PLAYER_REGEN_DISABLED") COMBAT=true'); show('combat',T()); L.execute('COMBAT=false ev("PLAYER_REGEN_ENABLED")'); show('loot',T())
L.execute('SlashCmdList.MINDLESSGRIND("macro")'); show('cursor',g.CURSOR); g.NOW=g.NOW+9
L.execute('table.insert(MACROS,1,{"Aaa","/x"}) tick()'); show('moved',g.MACROS[2][2]); show('other macro untouched',g.MACROS[1][2])
H=[75,1130,1978,3044,19434,2643,2973,1495,883,982,136,13165]
L,g,ns=run('HUNTER',H); L.execute('ev("PLAYER_ENTERING_WORLD") timers()'); P=g.press
print(ns.Loop.fight.text, len(ns.Loop.fight.text))
st(g,L,'nopet')
for i in range(5): show('no pet',P()); g.NOW=g.NOW+2
st(g,L,'@pet,exists,nodead'); L.execute('ev("UNIT_PET")'); show('aspect',P()); g.AURAS=L.eval('{{name="Aspect of the Hawk"}}'); g.NOW=g.NOW+2; show('pull',P())
L.execute('ev("PLAYER_REGEN_DISABLED") COMBAT=true'); show('combat',P()); L.execute('COMBAT=false ev("PLAYER_REGEN_ENABLED")'); show('mend',P()); L.execute('ev("UNIT_SPELLCAST_SUCCEEDED","player","x",136)'); show('loot',P()); g.NOW=g.NOW+3; show('pull',P())
g.MOUNT=True; show('mounted',P())
L.execute('SlashCmdList.MINDLESSGRIND("")  for _,f in ipairs(ALL) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,1) end end')
L,g,ns=run('HUNTER',[75,2973]); L.execute('ev("PLAYER_ENTERING_WORLD") timers()'); st(g,L); print(ns.Loop.fight.text); show('lvl1 hunter',g.press())
L,g,ns=run('ROGUE',[1752,2098]); L.execute('ev("PLAYER_ENTERING_WORLD") timers()'); st(g,L); print(ns.Loop.fight.text); show('lvl1 rogue',g.press())
L,g,ns=run('DRUID',[]); L.execute('SlashCmdList.MINDLESSGRIND("")')
print('OK')
