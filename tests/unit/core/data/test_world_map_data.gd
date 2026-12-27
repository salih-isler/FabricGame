extends GutTest
## Dünya haritası verisi: ülkeler çizilebilir ve pazarlar gerçek ülkelerinin üstünde durur.

const COUNTRIES: Dictionary[StringName, StringName] = {
	&"germany": &"DEU",
	&"italy": &"ITA",
	&"middle_east": &"IRQ",
	&"russia": &"RUS",
	&"usa": &"USA",
}


func test_every_land_can_be_drawn() -> void:
	var map := WorldMapData.shared()
	assert_gt(map.lands.size(), 150)
	for land in map.lands:
		if Geometry2D.triangulate_polygon(land.points).is_empty():
			fail_test("Çizilemeyen kara parçası: %s" % land.country)


func test_places_are_in_their_countries() -> void:
	var map := WorldMapData.shared()
	assert_eq(map.country_at(map.home), &"TUR", "Kayseri")
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	for market in data.market_list():
		assert_eq(map.country_at(market.map_position), COUNTRIES[market.id], market.id)
	assert_eq(map.country_at(Vector2(0.35, 0.5)), &"", "Atlas Okyanusu")
