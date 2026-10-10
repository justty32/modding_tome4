load("/data/general/grids/basic.lua")
newEntity{base="UP_WILDERNESS", define_as="ACADEMY_EXIT", name="返回大地圖"}
newEntity{base="DOWN", define_as="LEYLINE_ENTRANCE", name="靈脈實戰區（建議等級 3 起）", add_displays={mod.class.Grid.new{image="terrain/maze_teleport.png"}}, change_zone_auto_stairs=true, change_zone="magecraft+leyline", change_level=1}
