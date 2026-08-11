local ActorTalents = require "engine.interface.ActorTalents"

newBirthDescriptor {
    type = "class",
    name = "Esoterica",
    desc = {
        "異術者沿著主流學院與軍團之外的道路鍛鍊自身。",
        "他們可能書寫盧恩、調製釜藥，或讓狼血在戰場上燃燒。",
    },
    descriptor_choices = {
        subclass = {
            __ALL__ = "disallow",
            Runewright = "allow",
            Witch = "allow",
            ["Wolfblood Dancer"] = "allow",
        },
    },
    copy = {
        max_life = 100,
    },
}

newBirthDescriptor {
    type = "subclass",
    name = "Runewright",
    desc = {
        "盧恩術士不是符文的使用者，而是符文的書寫者。",
        "他們把奧術之力銘刻於自身，每一次引動銘文都在體內累積符文充能。",
        "特定的銘文組合會產生共鳴，帶來湧現式的被動效果。",
        "#GOLD#屬性修正：",
        "#LIGHT_BLUE# * +0 力量、+0 敏捷、+0 體質",
        "#LIGHT_BLUE# * +5 魔法、+3 意志、+2 靈巧",
        "#GOLD#每級生命：#LIGHT_BLUE# -1",
    },
    power_source = { arcane = true },
    stats = { mag = 5, wil = 3, cun = 2 },
    talents_types = {
        ["spell/runecraft"]        = { true, 0.3 },
        ["spell/runic-mastery"]    = { true, 0.3 },
        ["spell/inscription-lore"] = { true, 0.2 },
        ["spell/futhark-freyr"]    = { true, 0.2 },
        ["spell/futhark-heimdall"] = { false, 0.2 },
        ["spell/futhark-tyr"]      = { false, 0.2 },
        ["spell/staff-combat"]     = { true, 0.0 },
        ["cunning/survival"]       = { false, 0.0 },
    },
    talents = {
        [ActorTalents.T_MANA_POOL]         = 1,
        [ActorTalents.T_RUNE_CHARGE_POOL]  = 1,
        [ActorTalents.T_RW_ENGRAVE_RUNE]   = 1,
        [ActorTalents.T_RW_RUNIC_MASTERY]  = 1,
        [ActorTalents.T_RW_RESONANT_MIND]  = 1,
        [ActorTalents.T_RW_RUNEBOARD]      = 1,
    },
    copy = {
        max_life = 90,
        life_rating = 9,
        mana_regen = 0.5,
        resolvers.equipbirth {
            { type = "weapon", subtype = "staff", name = "elm staff", autoreq = true, ego_chance = -1000 },
            { type = "armor",  subtype = "cloth", name = "linen robe", autoreq = true, ego_chance = -1000 },
        },
        power_source = { arcane = true },
    },
    experience = 1.0,
}

newBirthDescriptor {
    type = "subclass",
    name = "Witch",
    desc = {
        "女巫是草藥、魔藥與咒術的調配者。",
        "她以藥草維生，以釜藥改寫戰場，以咒術把敵人的破綻縫成傷口。",
        "#GOLD#屬性修正：",
        "#LIGHT_BLUE# * +0 力量、+0 敏捷、+0 體質",
        "#LIGHT_BLUE# * +5 魔法、+2 意志、+3 靈巧",
        "#GOLD#每級生命：#LIGHT_BLUE# -1",
    },
    power_source = { arcane = true, nature = true },
    stats = { mag = 5, wil = 2, cun = 3 },
    talents_types = {
        ["spell/herbalism"] = { true, 1.3 },
        ["spell/hexcraft"] = { true, 0.3 },
        ["spell/cauldron"] = { false, 0.3 },
    },
    talents = {
        [ActorTalents.T_MANA_POOL]       = 1,
        [ActorTalents.T_WITCH_HERB_LORE] = 1,
        [ActorTalents.T_WITCH_BREW]      = 1,
        [ActorTalents.T_CP_EVIL_EYE]     = 1,
    },
    copy = {
        max_life = 90,
        life_rating = 9,
        mana_regen = 0.5,
        resolvers.equipbirth {
            { type = "weapon", subtype = "staff", name = "elm staff", autoreq = true, ego_chance = -1000 },
            { type = "armor",  subtype = "cloth", name = "linen robe", autoreq = true, ego_chance = -1000 },
        },
        power_source = { arcane = true, nature = true },
    },
    experience = 1.0,
}

newBirthDescriptor {
    type = "subclass",
    name = "Wolfblood Dancer",
    desc = {
        "狼血劍舞者以雙手重刃開路，以副手匕首撕開破綻。",
        "他們的戰法在短突進、前方斬擊與燃血爆發之間循環。",
        "#GOLD#屬性修正：",
        "#LIGHT_BLUE# * +5 力量、+4 敏捷、+1 體質",
        "#LIGHT_BLUE# * +0 魔法、+0 意志、+1 靈巧",
        "#GOLD#每級生命：#LIGHT_BLUE# +2",
    },
    power_source = { technique = true },
    stats = { str = 5, dex = 4, con = 1, cun = 1 },
    talents_types = {
        ["technique/wolf-blood"] = { true, 0.3 },
        ["technique/wolf-dance"] = { true, 0.3 },
        ["technique/2hweapon-assault"] = { true, 0.2 },
        ["technique/combat-techniques-active"] = { true, 0.1 },
        ["technique/combat-training"] = { true, 0.3 },
        ["technique/conditioning"] = { false, 0.1 },
        ["cunning/survival"] = { false, 0.0 },
    },
    talents = {
        [ActorTalents.T_STAMINA_POOL] = 1,
        [ActorTalents.T_CP_WOLF_BLOOD_OATH] = 1,
        [ActorTalents.T_CP_WOLF_STANCE] = 1,
        [ActorTalents.T_CP_WOLF_STRIKE] = 1,
        [ActorTalents.T_WEAPON_COMBAT] = 1,
        [ActorTalents.T_WEAPONS_MASTERY] = 1,
    },
    copy = {
        max_life = 120,
        life_rating = 12,
        stamina_regen = 0.4,
        resolvers.auto_equip_filters {
            MAINHAND = { type = "weapon", properties = { "twohanded" } },
            OFFHAND = { type = "weapon", subtype = "dagger" },
        },
        resolvers.equipbirth {
            { type = "weapon", subtype = "greatsword", name = "iron greatsword", autoreq = true, ego_chance = -1000 },
            { type = "weapon", subtype = "dagger", name = "iron dagger", autoreq = true, ego_chance = -1000 },
            { type = "armor", subtype = "heavy", name = "iron mail armour", autoreq = true, ego_chance = -1000 },
        },
        power_source = { technique = true },
    },
    experience = 1.0,
}

for _, world in ipairs { "Maj'Eyal", "Infinite", "Arena" } do
    getBirthDescriptor("world", world).descriptor_choices.class.Esoterica = "allow"
end
