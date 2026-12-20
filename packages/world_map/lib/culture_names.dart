import 'stable_rng.dart';

/// Reviewable name lists. Romanized only; no unverified scripts.
class CultureNameBank {
  const CultureNameBank({
    required this.townStarts,
    required this.townEnds,
    required this.streetWords,
    required this.givenNames,
  });

  final List<String> townStarts;
  final List<String> townEnds;
  final List<String> streetWords;
  final List<String> givenNames;
}

const cultureNameBanks = <String, CultureNameBank>{
  'angloFantasy': CultureNameBank(
    townStarts: ['Elm', 'Cairn', 'Har', 'Ash', 'Dun', 'Bram'],
    townEnds: ['hold', 'ford', 'gate', 'rise', 'vault', 'wood'],
    streetWords: ['Market', 'Church', 'Mill', 'Well', 'Bridge'],
    givenNames: ['Holt', 'Ivo', 'Bram', 'Mara', 'Nell', 'Pell'],
  ),
  'westernEuropean': CultureNameBank(
    townStarts: ['Mont', 'Belle', 'Clair', 'Roche', 'Val'],
    townEnds: ['ville', 'court', 'mont', 'ac', 'ay'],
    streetWords: ['Rue', 'Place', 'Pont', 'Marche'],
    givenNames: ['Luc', 'Marie', 'Henri', 'Claire', 'Jules'],
  ),
  'mediterranean': CultureNameBank(
    townStarts: ['Casa', 'Monte', 'Villa', 'Porto', 'Campo'],
    townEnds: ['mare', 'fiore', 'bianca', 'verde', 'alto'],
    streetWords: ['Via', 'Piazza', 'Porta', 'Fonte'],
    givenNames: ['Luca', 'Giulia', 'Marco', 'Elena', 'Nico'],
  ),
  'easternEuropean': CultureNameBank(
    townStarts: ['Nova', 'Bela', 'Zlata', 'Kamen', 'Lipa'],
    townEnds: ['grad', 'ov', 'ice', 'any', 'nik'],
    streetWords: ['Trg', 'Most', 'Ulica', 'Park'],
    givenNames: ['Mila', 'Ivan', 'Ana', 'Petr', 'Lena'],
  ),
  'russian': CultureNameBank(
    townStarts: ['Nov', 'Bel', 'Kras', 'Zelen', 'Star'],
    townEnds: ['gorod', 'sk', 'ovo', 'ino', 'grad'],
    streetWords: ['Ulitsa', 'Ploshchad', 'Most', 'Sad'],
    givenNames: ['Anya', 'Ivan', 'Mira', 'Oleg', 'Nadia'],
  ),
  'nordic': CultureNameBank(
    townStarts: ['Berg', 'Fjord', 'Lund', 'Havn', 'Dal'],
    townEnds: ['vik', 'by', 'nes', 'stad', 'holm'],
    streetWords: ['Gate', 'Brygge', 'Torg', 'Kai'],
    givenNames: ['Soren', 'Ingrid', 'Lars', 'Freya', 'Nils'],
  ),
  'alpine': CultureNameBank(
    townStarts: ['Alp', 'Stein', 'Berg', 'Tal', 'See'],
    townEnds: ['dorf', 'bach', 'egg', 'matt', 'horn'],
    streetWords: ['Gasse', 'Platz', 'Brucke', 'Weg'],
    givenNames: ['Lukas', 'Anna', 'Jonas', 'Mia', 'Felix'],
  ),
  'middleEastern': CultureNameBank(
    townStarts: ['Dar', 'Bab', 'Qasr', 'Ain', 'Madin'],
    townEnds: ['abad', 'iya', 'ara', 'un', 'at'],
    streetWords: ['Suq', 'Bab', 'Maydan', 'Qantara'],
    givenNames: ['Layla', 'Omar', 'Noor', 'Samir', 'Hana'],
  ),
  'westAfrican': CultureNameBank(
    townStarts: ['Kou', 'Ban', 'Sik', 'Tou', 'Dia'],
    townEnds: ['dougou', 'koro', 'la', 'ni', 'ba'],
    streetWords: ['Marche', 'Place', 'Puits', 'Arbre'],
    givenNames: ['Awa', 'Kofi', 'Aminata', 'Sekou', 'Fatou'],
  ),
  'swahili': CultureNameBank(
    townStarts: ['Ban', 'Kil', 'Mwa', 'Pan', 'Lam'],
    townEnds: ['ani', 'oni', 'amu', 'we', 'ini'],
    streetWords: ['Mtaa', 'Bandari', 'Soko', 'Pwani'],
    givenNames: ['Asha', 'Juma', 'Neema', 'Baraka', 'Zuri'],
  ),
  'southernAfrican': CultureNameBank(
    townStarts: ['Kwa', 'Um', 'Mo', 'Ga', 'Thaba'],
    townEnds: ['fontein', 'burg', 'stad', 'drift', 'kop'],
    streetWords: ['Straat', 'Mark', 'Werf', 'Pad'],
    givenNames: ['Thabo', 'Lerato', 'Sipho', 'Naledi', 'Johan'],
  ),
  'northAmerican': CultureNameBank(
    townStarts: ['Oak', 'Fair', 'Maple', 'River', 'Cedar'],
    townEnds: ['ton', 'ville', 'field', 'burg', 'view'],
    streetWords: ['Main', 'Oak', 'Market', 'Station'],
    givenNames: ['Avery', 'Jordan', 'Sam', 'Riley', 'Casey'],
  ),
  'latinAmerican': CultureNameBank(
    townStarts: ['Villa', 'San', 'Santa', 'Puerto', 'Campo'],
    townEnds: ['nueva', 'rica', 'flor', 'vista', 'sol'],
    streetWords: ['Calle', 'Plaza', 'Puente', 'Mercado'],
    givenNames: ['Lucia', 'Mateo', 'Sofia', 'Diego', 'Camila'],
  ),
  'andean': CultureNameBank(
    townStarts: ['Pata', 'Qori', 'Saya', 'Anti', 'Wayra'],
    townEnds: ['marca', 'pata', 'cocha', 'tambo', 'huasi'],
    streetWords: ['Plaza', 'Anden', 'Puente', 'Kancha'],
    givenNames: ['Sisa', 'Amaru', 'Killa', 'Inti', 'Nayra'],
  ),
  'chinese': CultureNameBank(
    townStarts: ['Qing', 'An', 'Lin', 'He', 'Shan'],
    townEnds: ['zhou', 'yang', 'cheng', 'xi', 'an'],
    streetWords: ['Jie', 'Qiao', 'Men', 'Shi'],
    givenNames: ['Mei', 'Jun', 'Lan', 'Wei', 'Hui'],
  ),
  'japanese': CultureNameBank(
    townStarts: ['Ao', 'Kawa', 'Mori', 'Hama', 'Saka'],
    townEnds: ['mura', 'machi', 'saki', 'no', 'hara'],
    streetWords: ['Dori', 'Bashi', 'Mon', 'Niwa'],
    givenNames: ['Aoi', 'Haru', 'Sora', 'Ren', 'Yui'],
  ),
  'korean': CultureNameBank(
    townStarts: ['Han', 'Song', 'Baek', 'Cheong', 'Dal'],
    townEnds: ['ju', 'won', 'san', 'po', 'dong'],
    streetWords: ['Gil', 'Gwangjang', 'Dari', 'Mun'],
    givenNames: ['Hana', 'Min', 'Soo', 'Joon', 'Ara'],
  ),
  'mongolian': CultureNameBank(
    townStarts: ['Altan', 'Kher', 'Tsagaan', 'Nogoon', 'Ulaan'],
    townEnds: ['gol', 'nuur', 'tal', 'uul', 'khuree'],
    streetWords: ['Zam', 'Talbay', 'Ovoo', 'Khuree'],
    givenNames: ['Temuulen', 'Sarangerel', 'Bat', 'Naran', 'Od'],
  ),
  'southeastAsian': CultureNameBank(
    townStarts: ['Ban', 'Song', 'Kamp', 'Muang', 'Pak'],
    townEnds: ['buri', 'thong', 'nam', 'mai', 'dao'],
    streetWords: ['Thanon', 'Talat', 'Saphan', 'Khlong'],
    givenNames: ['Mali', 'Arun', 'Suda', 'Niran', 'Dao'],
  ),
  'southAsian': CultureNameBank(
    townStarts: ['Nava', 'Chandra', 'Ganga', 'Surya', 'Kamal'],
    townEnds: ['pur', 'garh', 'nagar', 'ganj', 'wadi'],
    streetWords: ['Marg', 'Ghat', 'Bazaar', 'Pul'],
    givenNames: ['Asha', 'Rohan', 'Meera', 'Dev', 'Anika'],
  ),
  'pacific': CultureNameBank(
    townStarts: ['Moana', 'Nuku', 'Vai', 'Hale', 'Ava'],
    townEnds: ['loa', 'tea', 'nui', 'lani', 'motu'],
    streetWords: ['Ala', 'Awa', 'Malae', 'Kai'],
    givenNames: ['Moana', 'Tane', 'Leilani', 'Kai', 'Aroha'],
  ),
};

String generateCultureName(String cultureId, int seed, {String kind = 'town'}) {
  final bank = cultureNameBanks[cultureId] ?? cultureNameBanks['angloFantasy']!;
  final rng = Mulberry32(seed);
  if (kind == 'street') return rng.pick(bank.streetWords);
  if (kind == 'person') return rng.pick(bank.givenNames);
  return '${rng.pick(bank.townStarts)}${rng.pick(bank.townEnds)}';
}
