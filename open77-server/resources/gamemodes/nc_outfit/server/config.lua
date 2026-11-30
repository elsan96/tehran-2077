-- nc_outfit settings (server only)
OutfitConfig = {
    -- default outfit; game records checked with open77_data (unisex)
    -- slot names match Open77.clothing.set
    Default = {
        inner_chest = "Items.TShirt_01_basic_01",
        outer_chest = "Items.Jacket_01_basic_01",
        legs        = "Items.Pants_01_basic_01",
        feet        = "Items.CasualShoes_01_basic_01",
    },

    -- a full-body outfit in this slot counts as dressed: nothing is added
    OutfitSlot = "outfit",

    -- each player may ask for a check at most this many times per window
    RateLimit = { max = 4, window = 60 },
}
