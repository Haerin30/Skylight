/// Realms of Sky: Children of the Light used across wax events and shards.
enum SkyRealm {
  isleOfDawn(
    name: 'Isle of Dawn',
    shortName: 'Isle',
    accentHex: 0xFFE6C88C,
  ),
  daylightPrairie(
    name: 'Daylight Prairie',
    shortName: 'Prairie',
    accentHex: 0xFF7ED9A4,
  ),
  hiddenForest(
    name: 'Hidden Forest',
    shortName: 'Forest',
    accentHex: 0xFF5FB8D9,
  ),
  valleyOfTriumph(
    name: 'Valley of Triumph',
    shortName: 'Valley',
    accentHex: 0xFFF29C6B,
  ),
  goldenWasteland(
    name: 'Golden Wasteland',
    shortName: 'Wasteland',
    accentHex: 0xFF8AA874,
  ),
  vaultOfKnowledge(
    name: 'Vault of Knowledge',
    shortName: 'Vault',
    accentHex: 0xFFA68BF5,
  ),
  eyeOfEden(
    name: 'Eye of Eden',
    shortName: 'Eden',
    accentHex: 0xFFE85D75,
  );

  const SkyRealm({
    required this.name,
    required this.shortName,
    required this.accentHex,
  });

  final String name;
  final String shortName;
  final int accentHex;
}
