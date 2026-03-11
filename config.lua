Config = {}

Config.EnterLocation = {
    coords = vec3(1183.8840, -3321.9319, 6.1924),
    heading = 266.7475,
    label = "Recycling Plant",
    zoneSize = vec3(1.0, 1.0, 2.0),
    blip = {
        enabled = true,
        sprite = 365,
        color = 3,
        scale = 0.8,
        label = "Recycling Plant",
    },
}

Config.Shell = {
    model = "k4_warehouse4_shell",
    spawnCoords = vec3(1204.0823, -3275.5063, -77.7115),
    spawnHeading = 328.9956,
    playerSpawn = vec4(1209.2908, -3282.3892, -79.2059, 54.7967),
    exitDoor = vec4(1209.8431, -3282.5786, -79.2059, 237.8670),
    outsideReturn = vec4(1183.8840, -3321.9319, 6.1924, 266.7475),
    deskProp = {
        model = "prop_office_desk_01",
        coords = vec4(1195.5105, -3269.9217, -79.8000, 238.0000),
    },
    clockInProp = {
        model = "prop_laptop_01a",
        coords = vec4(1195.5105, -3269.9217, -79.4500, 238.0000),
    },
}

Config.RecycleBoxes = {
    {model = "prop_boxpile_06a", coords = vec4(1199.4584, -3268.8020, -80.2059, 150.0), label = "Supply Box"},
    {model = "prop_boxpile_06a", coords = vec4(1202.5798, -3270.5975, -80.2059, 150.0), label = "Supply Box"},
    {model = "prop_boxpile_06a", coords = vec4(1205.7012, -3272.3930, -80.2059, 150.0), label = "Supply Box"},
    {model = "prop_boxpile_06a", coords = vec4(1208.8226, -3274.1885, -80.2059, 150.0), label = "Supply Box"},
    {model = "prop_boxpile_06a", coords = vec4(1211.9441, -3275.9841, -80.2059, 150.0), label = "Supply Box"},
}

Config.DropOff = {
    coords = vec4(1211.8251, -3279.8706, -79.2069, 242.8136),
    size = vec3(2.0, 2.0, 2.0),
}

Config.ScrapBin = {
    model = "prop_recyclebin_04_b",
    coords = vec4(1201.7839, -3278.5312, -80.2058, 149.9445),
    label = "Scrap Materials",
    stashName = "recycling_scrapper",
    slots = 10,
    maxWeight = 100000,
    efficiency = 1.0,
    canRecycle = {"phone", "recycle_box", "WEAPON_PISTOL"},
}

Config.Recyclables = {
    phone = {
        recycleAmount = 1,
        recycleTime = 3,
        rewards = {
            {item = "copper", label = "Copper", minAmount = 1, maxAmount = 2},
            {item = "plastic", label = "Plastic", minAmount = 1, maxAmount = 3},
            {item = "glass", label = "Glass", minAmount = 1, maxAmount = 2},
        },
        bonusRewards = {
            {item = "metalscrap", label = "Metal Scrap", minAmount = 1, maxAmount = 1},
        },
    },
    recycle_box = {
        recycleAmount = 1,
        recycleTime = 4,
        rewards = {
            {item = "plastic", label = "Plastic", minAmount = 2, maxAmount = 5},
            {item = "metalscrap", label = "Metal Scrap", minAmount = 1, maxAmount = 3},
            {item = "rubber", label = "Rubber", minAmount = 1, maxAmount = 2},
        },
        bonusRewards = {
            {item = "copper", label = "Copper", minAmount = 1, maxAmount = 2},
        },
    },
    WEAPON_PISTOL = {
        recycleAmount = 1,
        recycleTime = 6,
        rewards = {
            {item = "steel", label = "Steel", minAmount = 3, maxAmount = 6},
            {item = "metalscrap", label = "Metal Scrap", minAmount = 2, maxAmount = 5},
            {item = "iron", label = "Iron", minAmount = 2, maxAmount = 4},
        },
        bonusRewards = {
            {item = "aluminum", label = "Aluminum", minAmount = 1, maxAmount = 3},
        },
    },
}

Config.Reward = {
    item = "recycle_box",
    label = "Recycle Box",
    min = 1,
    max = 3,
}

Config.RecyclePed = {
    model = "s_m_y_garbage",
    coords = vec4(1196.5222, -3270.2856, -79.2059, 237.9866),
    label = "Recycling Vendor",
}

Config.TradeRewards = {
    {item = "copper", label = "Copper", min = 1, max = 3},
    {item = "plastic", label = "Plastic", min = 2, max = 8},
    {item = "metalscrap", label = "Metal Scrap", min = 1, max = 5},
    {item = "steel", label = "Steel", min = 1, max = 2},
    {item = "glass", label = "Glass", min = 1, max = 6},
    {item = "iron", label = "Iron", min = 1, max = 3},
    {item = "rubber", label = "Rubber", min = 1, max = 3},
    {item = "aluminum", label = "Aluminum", min = 1, max = 4},
}

Config.ProgressTime = 5000

Config.ProgressAnimation = {
    dict = "mini@repair",
    clip = "fixing_a_player",
}

Config.Notifications = {
    clockedIn = {title = "Recycling Plant", message = "You clocked in. Start scrapping!", type = "success"},
    clockedOut = {title = "Recycling Plant", message = "You clocked out.", type = "inform"},
    alreadyClockedIn = {title = "Recycling Plant", message = "You are already clocked in!", type = "error"},
    notClockedIn = {title = "Recycling Plant", message = "You are not clocked in!", type = "error"},
    receivedItem = {title = "Recycling Plant", message = "You received %sx %s", type = "success"},
    scrappingFailed = {title = "Recycling Plant", message = "You failed to scrap this item.", type = "error"},
    inventoryFull = {title = "Recycling Plant", message = "Your inventory is full!", type = "error"},
}
