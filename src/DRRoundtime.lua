-- DRRoundtime v0.1.0 -- DragonRealms Frontend
DRRoundtime = DRRoundtime or {}
local RT = DRRoundtime
RT.version = "0.1.0"
if RT.timer then killTimer(RT.timer); RT.timer = nil end
if RT.themeHandler then killAnonymousEventHandler(RT.themeHandler) end
RT.editing = false
RT.items = RT.items or {}
local specs = {
  {id="roundtime", label="RT", field="roundtime_end", x=270, y=80},
  {id="casttime", label="Cast", field="cast_roundtime_end", x=370, y=80}
}
local colors = {
  mudlet={"#85601E","#536C99"}, shadowsteel={"#80652E","#85444E"},
  cyberpunk={"#B07828","#7553AD"}, damaris={"#875E32","#7752A0"},
  spectral={"#477C59","#356F87"}, bloodash={"#A55B2E","#914650"},
  hollow={"#806B36","#596D46"}, vanguard={"#956A30","#386D9B"},
  overdrive={"#587B28","#356F80"}, parchment={"#925021","#654780"}
}
function RT.build()
  for i,s in ipairs(specs) do
    if not RT.items[s.id] then
      local entry=DRWindowManager.create(s.id,{title=s.label,x=s.x,y=s.y,width=110,height=54,visible=false})
      local gauge=Geyser.Gauge:new({name="DRCountdown_"..s.id,x=0,y=0,width="100%",height="100%"},entry.content)
      RT.items[s.id]={entry=entry,gauge=gauge,spec=s,index=i,ending=nil,total=0,visible=false}
    end
  end
end
function RT.style()
  local tm=DRThemeManager
  local t=tm.get()
  local f=tm.getFonts()
  local palette=colors[tm.currentId] or colors.mudlet
  for _,item in pairs(RT.items) do
    local c=palette[item.index]
    item.gauge:setStyleSheet(
      "background-color:"..c.."; border-radius:3px;",
      "background-color:"..t.panel.."; border:1px solid "..c.."; border-radius:3px;",
      string.format("background-color:transparent; color:#FFFFFF; font-family:'%s'; font-size:14px; font-weight:bold;",f.data))
    -- Dark text on the light empty area would be unreadable over the fill;
    -- use a dark trough for this theme as well.
    if tm.currentId=="parchment" then
      item.gauge:setStyleSheet("background-color:"..c.."; border-radius:3px;", "background-color:#493B30; border:1px solid "..c.."; border-radius:3px;",string.format("background-color:transparent; color:#FFFFFF; font-family:'%s'; font-size:14px; font-weight:bold;",f.data))
    end
  end
end
local function controls(item,show)
  local w=item.entry.container
  for _,label in ipairs({w.adjLabel,w.exitLabel,w.minimizeLabel}) do
    if show then label:show() else label:hide() end
  end
end
function RT.update()
  local now=getEpoch()
  local bridge=DRBridge or {}
  local offset=tonumber(bridge.server_time_offset) or 0
  for _,item in pairs(RT.items) do
    local ending=tonumber(bridge[item.spec.field]) or 0
    local remaining=math.max(0,ending+offset-now)
    if ending~=item.ending then
      item.ending=ending
      item.total=remaining
    end
    if remaining>0 then item.total=math.max(item.total,remaining) end
    local visible=RT.editing or remaining>0
    if visible then
      if not item.visible or item.entry.container.hidden then
        DRWindowManager.show(item.spec.id)
        item.visible=true
        controls(item,RT.editing)
      end
      local fraction=remaining>0 and math.min(1,remaining/math.max(item.total,0.001)) or 1
      local number=remaining>0 and math.ceil(remaining) or 10
      item.gauge:setValue(fraction*1000,1000,item.spec.label..": "..number)
    elseif item.visible then
      DRWindowManager.hide(item.spec.id)
      item.visible=false
    end
  end
end
function RT.edit(enabled)
  RT.editing=enabled==true
  RT.update()
  for _,item in pairs(RT.items) do
    if item.visible then controls(item,RT.editing) end
  end
end
function RT.tick()
  RT.timer=nil
  RT.update()
  RT.timer=tempTimer(0.05,RT.tick)
end
RT.build()
RT.style()
RT.themeHandler=registerAnonymousEventHandler("DRThemeChanged","DRRoundtime.style")
RT.tick()
cecho("\n<green>[DuskdreamGUI] <white>Roundtime v"..RT.version.." loaded.\n")
