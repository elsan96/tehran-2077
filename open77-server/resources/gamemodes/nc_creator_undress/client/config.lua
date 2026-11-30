-- nc_creator_undress settings
UndressConfig = {
    -- slots emptied while the creator is open (names from Open77.equipment.slots)
    Slots = { "Head", "Face", "InnerChest", "OuterChest", "Legs", "Feet", "Outfit" },

    -- true: underwear is removed too (fully naked, as the owner asked)
    ClearUnderwear = true,
    UnderwearSlots = { "UnderwearTop", "UnderwearBottom" },

    -- after a body switch inside the creator the game re-equips the clothes;
    -- undress again after these delays (milliseconds)
    ReclearDelaysMs = { 400, 1200, 2500 },

    -- restore the clothes after the creator closes
    RestoreClothes = true,
    RestoreDelayMs = 800,
}
