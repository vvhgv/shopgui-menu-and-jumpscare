import xml.etree.ElementTree as ET
n=0
def item(cls,name,props='',kids=''):
    global n;n+=1
    return f'<Item class="{cls}" referent="RBX{n}"><Properties><string name="Name">{name}</string>{props}</Properties>{kids}</Item>\n'
def src(cls,name):
    s=open(name+'.luau').read(); assert ']]>' not in s
    return item(cls,name,f'<ProtectedString name="Source"><![CDATA[{s}]]></ProtectedString>')
b=lambda k,v:f'<bool name="{k}">{"true" if v else "false"}</bool>'
fl=lambda k,v:f'<float name="{k}">{v}</float>'
tok=lambda k,v:f'<token name="{k}">{v}</token>'
v3=lambda k,x,y,z:f'<Vector3 name="{k}"><X>{x}</X><Y>{y}</Y><Z>{z}</Z></Vector3>'
c3=lambda k,r,g,bl:f'<Color3 name="{k}"><R>{r/255}</R><G>{g/255}</G><B>{bl/255}</B></Color3>'
c8=lambda r,g,bl:f'<Color3uint8 name="Color3uint8">{0xff000000|r<<16|g<<8|bl}</Color3uint8>'
def cf(x,y,z,r=(1,0,0,0,1,0,0,0,1)):
    return f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>'+''.join(f'<R{i//3}{i%3}>{v}</R{i//3}{i%3}>' for i,v in enumerate(r))+'</CoordinateFrame>'
sm=tok('TopSurface',0)+tok('BottomSurface',0)
url=lambda k,u:f'<Content name="{k}"><url>{u}</url></Content>'
base=item('Part','Baseplate',b('Anchored',1)+b('Locked',1)+v3('size',2048,16,2048)+cf(0,-8,0)+c8(91,91,91)+sm,
  item('Texture','Texture',url('Texture','rbxassetid://6372755229')+tok('Face',1)+fl('StudsPerTileU',8)+fl('StudsPerTileV',8)+fl('Transparency',.8)+c3('Color3',0,0,0)))
spawn=item('SpawnLocation','SpawnLocation',b('Anchored',1)+v3('size',12,1,12)+cf(0,.5,0)+c8(163,162,165)+sm,
  item('Decal','Decal',url('Texture','rbxasset://textures/SpawnLocation.png')+tok('Face',1)))
mon=item('Model','Murkhide','',item('Part','Root',b('Anchored',1)+b('CanCollide',1)+fl('Transparency',1)+v3('size',4,8,6)+cf(0,4,-28,(-1,0,0,0,1,0,0,0,-1))+sm))
out='<roblox version="4">\n'+item('Workspace','Workspace','',base+spawn+mon)
out+=item('Players','Players',fl('RespawnTime',3))
out+=item('Lighting','Lighting',c3('Ambient',70,70,70)+c3('OutdoorAmbient',70,70,70)+fl('Brightness',3)+'<string name="TimeOfDay">14:30:00</string>'+tok('Technology',3)+b('GlobalShadows',1)+fl('ShadowSoftness',.2),
  item('BloomEffect','Bloom')+item('Atmosphere','Atmosphere')+item('Sky','Sky'))
out+=item('ReplicatedStorage','ReplicatedStorage','',src('ModuleScript','MurkhideSculptor')+src('ModuleScript','MurkhideItems')+src('ModuleScript','MurkhideScares')+src('ModuleScript','MurkhideSounds')+item('RemoteEvent','MurkhidePlay')+item('RemoteEvent','MurkhideScare')+item('RemoteFunction','MurkhideBuy')+item('RemoteEvent','MurkhideControl'))
out+=item('ServerScriptService','ServerScriptService','',''.join(src('Script',x) for x in('MurkhideAI','MurkhideGame','MurkhideShop','MurkhideVersus')))
out+=item('StarterPlayer','StarterPlayer','',item('StarterPlayerScripts','StarterPlayerScripts','',''.join(src('LocalScript',x) for x in('MurkhideClient','MurkhideHorror','MurkhideShopGui','MurkhideVersusGui'))))
out+='</roblox>\n'
open('Murkhide.rbxlx','w').write(out)
t=ET.parse('Murkhide.rbxlx')
for i in t.iter('Item'):
    s=i.find("Properties/ProtectedString")
    if s is not None:
        nm=i.find("Properties/string").text; assert s.text==open(nm+'.luau').read(),nm; print('verified',i.get('class'),nm)
