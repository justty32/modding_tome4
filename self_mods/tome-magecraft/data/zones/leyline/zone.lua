-- Static map inputs are evaluated per floor (Static.lua:loadMap).
return {
 name="靈脈實戰區", level_range={3,25}, level_scheme="player", max_level=3,
 width=39, height=25, persistent="zone", all_lited=true,
 min_material_level=1, max_material_level=3,
 actor_adjust_level=function(zone,level,e) return zone.base_level + (level.level-1)*2 + e:getRankLevelAdjust() end,
 generator={map={class="engine.generator.map.Static", map="magecraft+leyline"},
 object={class="engine.generator.object.Random", nb_object={4,6}}},
}
