// Wynn's lines in the Lantern Bath, one list per step id (CONTRACT.md section 5). Plain script: loaded before room.js.
// Wynn: the castle's gentle ghost. Melancholy-sweet, polite, archival ("I believe the entry reads"), sighs then brightens.
// Another second attendant registers its own table the same way: window.BATH_SECOND_LINES[id] = { stepId: [lines] }.
(function () {
  const L = window.BATH_SECOND_LINES = window.BATH_SECOND_LINES || {};
  L.wynn = {
    basin: [
      'Is it warm? Do tell me. I can\'t feel it anymore, so I\'ve rather taken up asking.',
      'I believe the entry reads: two copper basins, polished weekly. Never once by me.',
    ],
    sit: [
      'I\'ll go the short way. [giggles] Straight through, I\'m afraid.',
      'The bath remembers you, I think. It\'s being very gentle.',
    ],
    warm: [
      'His name is Bartholomew. The lion, I mean. I named him my first winter here, and nobody objected.',
      '[sighs] I can\'t tell if it\'s hot anymore. [brightens] But you\'ve gone pink, so I shall note \'satisfactory\'.',
      'Steam! It\'s the only weather I can keep indoors. I believe the entry reads: \'water, warm, to the shoulders.\'',
    ],
    hair: [
      'May I take this side? [giggles] Oh, look, that bubble has a little window in it.',
      'Two hundred years ago it was egg yolk and vinegar. You\'ve no idea how lucky you are.',
      'I believe the entry reads: \'hair washed, much splashing, nobody drowned.\' Same as ever.',
    ],
    arms: [
      'And this one to me, please. My hands go a little through things when I\'m nervous.',
      '[giggles] The sponge squeaks. It sounds exactly like the archive door.',
      'Tell me if I press too hard. I simply can\'t judge it anymore.',
    ],
    back: [
      'Pardon me, I\'ve drifted into the rim a little. [giggles] Your shoulder is just here.',
      'I kneaded bread for the kitchens once. My hands remember, even if they\'ve misplaced the rest.',
      '[sighs] Nobody has needed my hands in ages. [brightens] There. That knot is filed away.',
    ],
    feet: [
      'Feet! I\'d forgotten about feet. May I count your toes? An archivist\'s habit.',
      '[giggles] A bubble sat on your big toe. That deserves its own entry.',
      'A little warm water over them? I can\'t tell how warm. Wiggle if it\'s wrong.',
    ],
    rinse: [
      'Goodbye, bubbles. [sighs] They never stay. [brightens] But there are always more.',
      'I\'ll do this shoulder. Tell me when it\'s too much. I\'ll guess, and probably guess wrong.',
      'I believe the entry reads: \'rinsed thoroughly, emerged pink.\'',
    ],
    towel: [
      'I brought the rose one for your shoulders. Is it warm? Please say yes. I can\'t tell.',
      '[giggles] You look like a letter folded for posting.',
      'They hung towels just there, long ago. My dear, it\'s lovely to see it used again.',
    ],
    mirror: [
      'I never show up in these. I find it restful, honestly.',
      '[giggles] I always drew a little heart in the corner. Nobody ever caught me.',
      '[sighs] Two hundred years, and it still fogs at the edges first. [brightens] Some things keep.',
    ],
    tea: [
      'I\'ll watch you drink it. Watching tea is nearly as good as tea, I\'ve found.',
      '[sighs] I had a cup with a chip just there. [brightens] I believe it\'s still in the archive.',
      'Steam off the tea, steam off you. The whole room is breathing out.',
    ],
    // answers to the playful moments of the scrub (the player blows foam, squeezes a hand, guesses the back drawing, wiggles, splashes)
    playHair: [
      'Again! Oh, do it again. [giggles] That one floated straight through me.',
      '[giggles] I caught one! Well. It went through my hand. Same thing, really.',
    ],
    playArms: [
      '[giggles] May I have a squeeze too? I shan\'t feel it, but I should like it for the record.',
      'I believe the entry reads: \'hands held, briefly, with jam.\' How lovely.',
    ],
    playBack: [
      'It was a heart. I watched. [giggles] I always tell. I\'m hopeless at secrets.',
    ],
    playFeet: [
      'They\'re waving at me too! [giggles] Hello, toes. I\'ve recorded all ten.',
    ],
    playRinse: [
      'I\'m on your side! [giggles] Splash her again. I can\'t get wet, so I\'m very brave.',
      '[gasps] A splash war! The last one in this room was in eighteen-oh-four. You\'re winning.',
    ],
    early: [
      'Oh. [sighs] Well. The bubbles will wait for you. They\'re patient, for bubbles.',
      'Already? I\'ll mark it \'to be continued\'. [giggles] The archive is full of those.',
    ],
    chat: [
      'Good evening. I was reading the mirror. It has nothing to say about me, which is restful.',
      '[sighs] I catalogued this room once. Then someone lost the page. [brightens] I\'m so glad it\'s found.',
      'I believe the entry reads: \'one lion, two basins, no ghosts.\' I\'ve amended it in pencil.',
    ],
    finish: [
      '[sighs] Clean and cosy. I believe the entry reads: \'a very good evening.\'',
      'I counted every bubble. Well, most of them. [giggles] The rest I shall estimate, archivally.',
    ],
  };
})();
