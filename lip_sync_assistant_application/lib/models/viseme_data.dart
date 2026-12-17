
class VisemeData {
  final String name;
  final String imagePath;
  final String description;
  final List<String> exampleWords;
  final String? audioPath;

  const VisemeData({
    required this.name,
    required this.imagePath,
    required this.description,
    required this.exampleWords,
    this.audioPath,
  });
}

const List<VisemeData> visemes = [
  VisemeData(
    name: 'Rest',
    imagePath: 'assets/visemes/rest.png',
    description:
        'The resting or neutral mouth position. It is commonly used '
        'when the speaker is silent or between spoken sounds.',
    exampleWords: ['Silence', 'Pause'],
  ),
  VisemeData(
    name: 'A / I',
    imagePath: 'assets/visemes/ai.png',
    description:
        'A mouth shape used for open vowel sounds. The jaw opens '
        'to help form the sound.',
    exampleWords: ['Cat', 'Hi', 'My'],
    audioPath: 'assets/audio/ai.mp3',
  ),
  VisemeData(
    name: 'E',
    imagePath: 'assets/visemes/e.png',
    description:
        'A mouth shape commonly associated with the E vowel. '
        'The lips are generally more spread than rounded.',
    exampleWords: ['See', 'Bed', 'Red'],
    audioPath: 'assets/audio/e.mp3',
  ),
  VisemeData(
    name: 'O',
    imagePath: 'assets/visemes/o.png',
    description:
        'A rounded mouth shape commonly associated with the O vowel.',
    exampleWords: ['Go', 'No', 'Open'],
    audioPath: 'assets/audio/o.mp3',
  ),
  VisemeData(
    name: 'U',
    imagePath: 'assets/visemes/u.png',
    description:
        'A rounded vowel mouth shape. The lips are usually pushed '
        'forward and held in a smaller opening.',
    exampleWords: ['You', 'Food', 'Blue'],
    audioPath: 'assets/audio/u.mp3',
  ),
  VisemeData(
    name: 'M / B / P',
    imagePath: 'assets/visemes/mbp.png',
    description:
        'The lips come together to form these sounds. This is a '
        'closed-lip mouth position.',
    exampleWords: ['Mama', 'Ball', 'Pop'],
    audioPath: 'assets/audio/mbp.mp3',
  ),
  VisemeData(
    name: 'F / V',
    imagePath: 'assets/visemes/fv.png',
    description:
        'The upper teeth make contact with the lower lip to form '
        'these sounds.',
    exampleWords: ['Five', 'Fan', 'Van'],
    audioPath: 'assets/audio/fv.mp3',
  ),
  VisemeData(
    name: 'L',
    imagePath: 'assets/visemes/l.png',
    description:
        'The tongue tip moves toward the area behind the upper '
        'front teeth while forming the sound.',
    exampleWords: ['Love', 'Light', 'Hello'],
    audioPath: 'assets/audio/l.mp3',
  ),
  VisemeData(
    name: 'W / Q',
    imagePath: 'assets/visemes/wq.png',
    description:
        'A rounded-lip mouth position commonly associated with '
        'W sounds and the beginning of some Q sounds.',
    exampleWords: ['We', 'Water', 'Queen'],
    audioPath: 'assets/audio/wq.mp3',
  ),
];
