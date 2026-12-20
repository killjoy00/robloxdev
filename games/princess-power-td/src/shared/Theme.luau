--!strict
-- Text styles for every menu, label and sign, after the Pack One design system: Source
-- Sans for body text and a condensed bold face for display text. Roblox ships Source Sans
-- Pro (Source Sans 3's predecessor) and Roboto Condensed (closest to Barlow Condensed).
-- FontFace fonts render crisply at any size, unlike the older Gotham Font enums.
local Theme = {}
local source = "rbxasset://fonts/families/SourceSansPro.json"
local condensed = "rbxasset://fonts/families/RobotoCondensed.json"
Theme.body = Font.new(source, Enum.FontWeight.Regular)
Theme.semibold = Font.new(source, Enum.FontWeight.SemiBold)
Theme.bold = Font.new(source, Enum.FontWeight.Bold)
Theme.display = Font.new(condensed, Enum.FontWeight.Bold)
return Theme
