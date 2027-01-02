"""The photoreal residents, one recipe each. make_person.py turns a recipe into model/folk/<id>.glb.

Colours are 0..1. Body numbers are MakeHuman's: age .5 is 25 years, 1 is 90; weight and muscle .5 are middling. Looks follow
"look" in data/npcs/<id>.json. All parts are CC0 (CREDITS.md)."""
import copy
import random

M, W = 1.0, 0.0
FACES = {'Fcl_EYE_Close': {'eye-*-closure': 1.0}, 'Fcl_MTH_A': {'mouth-open': .55}, 'Fcl_MTH_I': {'mouth-retraction': .5, 'mouth-open': .15}, 'Fcl_MTH_U': {'mouth-pursing': .7, 'mouth-open': .1},
         'Fcl_MTH_E': {'mouth-open': .3, 'mouth-retraction': .35}, 'Fcl_MTH_O': {'mouth-open': .4, 'mouth-pursing': .5}, 'Fcl_MTH_Fun': {'mouth-corner-puller': .6, 'eye-*-slit': .15}, 'Fcl_BRW_Surprised': {'eyebrows-*-up': .7}}
# what makes one face not another: each axis is drawn for a person from their own seed, then what the recipe asks for is laid over it
AXES = [('nose/nose-width2-', .5), ('nose/nose-scale-vert-', .4), ('nose/nose-hump-', .4), ('nose/nose-volume-', .3), ('nose/nose-point-width-', .5), ('chin/chin-width-', .5), ('chin/chin-prominent-', .4),
        ('chin/chin-height-', .35), ('cheek/*-cheek-bones-', .5), ('cheek/*-cheek-volume-', .4), ('mouth/mouth-scale-horiz-', .35), ('mouth/mouth-lowerlip-height-', .4), ('mouth/mouth-upperlip-height-', .4),
        ('eyes/*-eye-scale-', .25), ('eyes/*-eye-height2-', .3), ('forehead/forehead-scale-vert-', .4), ('head/head-scale-horiz-', .25), ('head/head-fat-', .3), ('ears/*-ear-scale-', .3)]


def face(seed, ask, woman=False):
    r = random.Random(seed)
    out = {}
    for a, k in AXES:
        v = max(-1, min(1, r.gauss(0, .55))) * k
        out[a + ('incr' if v > 0 else 'decr')] = round(abs(v), 3)
    if woman:      # softer brows and jaw, fuller lips
        out.update({'mouth/mouth-upperlip-volume-incr': .3, 'mouth/mouth-lowerlip-volume-incr': .25, 'forehead/forehead-nubian-decr': .2, 'chin/chin-width-decr': .25})
        out.pop('chin/chin-width-incr', None)
    for k in ask:
        out.pop(k.replace('incr', 'decr') if 'incr' in k else k.replace('decr', 'incr'), None)
    out.update(ask)
    return {k: v for k, v in out.items() if v > .02}


def g(name, *dyes, **more):
    return {'from': 'clothes/' + name, 'dye': list(dyes), **more}


# the photographed garments and where their parts lie on their own pictures
JEANS2, JEANS3, JEANS5 = [[0, .41, .785, 1]], [[0, 0, .845, .605]], [[0, .55, .6, 1]]
JEANS1, SHOES1 = [[.36, 0, .72, 1]], [[0, .06, .31, .32]]


def jumper(top, legs, **k):       # a long-sleeved jersey and jeans
    return g('male_casualsuit02', {'flat': 1, **top, 'keep': JEANS2}, {**legs, 'only': JEANS2}, **k)


def shirt(top, legs=None, **k):   # a buttoned shirt and jeans, or the shirt alone
    return g('male_casualsuit03', {'flat': 1, **top, 'keep': JEANS3}, *([{**legs, 'only': JEANS3}] if legs else []), **({} if legs else {'without': JEANS3}), **k)


def blouse(top, **k):             # a woman's buttoned blouse, without the skirt it comes with
    return g('female_elegantsuit01', {'flat': 1, **top}, without=[[0, .1, .77, .5]], **k)


def jacket(coat, under, legs, **k):   # a jacket with pockets over a striped shirt and jeans
    return g('male_casualsuit05', {**coat, 'keep': JEANS5 + UNDER5}, {'flat': 1, **under, 'only': UNDER5}, {**legs, 'only': JEANS5}, **k)


UNDER5 = [[0, .11, .145, .22], [.585, 0, .67, .31], [.84, .25, .96, .56], [.6, .55, .8, .63]]


def skirt(how, **k):
    return g('toigo_long_full_skirt', {'flat': 1, **how}, **k)


def sweater(how, **k):
    return g('toigo_fisherman_sweater', {'weave': 'knit', **how}, grow=.003, **k)


def knitcap(how):
    return g('aethelraed_unraed_cloche_hat', {'flat': 1, 'weave': 'knit', 'fold': 0, **how}, size=512, grow=.004)


def round_glasses(rim=None):
    return g('toigo_round_glasses_leopard', *([{'fill': rim, 'flat': 1, 'weave': 'oil'}] if rim else []), hard=1, without=[[0, 0, 1, .36]], size=256, rough=.3, grow=.0004, move=[0, -.002, -.005])


BOOTS = g('toigo_ankle_boots_male', {'fill': [.16, .11, .08], 'weave': 'leather', 'flat': 1}, size=512, rough=.55)
SHOES = {'from': 'clothes/shoes01', 'rough': .45, 'size': 512, 'gamma': 1.3}
BLACK_SHOES = {'from': 'clothes/shoes04', 'rough': .45, 'size': 512}
MJ = {'from': 'clothes/toigo_mj_cloth_shoes', 'rough': .6, 'size': 512}
LEATHER = {'fill': [.27, .16, .09], 'weave': 'leather', 'rough': .6}


def person(sex, age, weight, height, skin, *, muscle=.5, race='caucasian', seed=1, shape=None, hair=(), clothes=None, extra=None, eyes='brown', brow='eyebrow001', brow_tone=None, lash=None, beard=(), **k):
    mix = race if isinstance(race, dict) else {race: 1.0}
    return {'body': {'gender': sex, 'age': age, 'muscle': muscle, 'weight': weight, 'proportions': .6, 'height': height, 'race': {q: mix.get(q, 0.) for q in ('asian', 'caucasian', 'african')}},
            'shape': face(seed, shape or {}, sex < .5), 'faces': FACES, 'face_units': max(mix, key=mix.get), 'skin': 'skins/' + skin,
            'scalp_from': 'skins/old_caucasian_male/old_lightskinned_male_diffuse.png', 'scalp': [178, 120],
            'beard_from': 'skins/jartur69_old_slavic_male_with_genitals_and_beard/Jartur_old_Slavic_Male_with_Genitals_and_beard_lsdif.png',
            'look': {'eyes': EYES[eyes], 'brows': {'from': 'eyebrows/' + brow, **(brow_tone or {})}, 'lashes': {'from': 'eyelashes/eyelashes0' + ('2' if sex > .5 else '1'), **(lash or {})}, 'teeth': 'teeth/teeth_shape02',
                     'hair': list(hair), 'beard': list(beard), 'clothes': clothes or {}, 'extra': extra or {}}, **k}


EYES = {'brown': {'map': 'eyes/materials/brown_eye.png', 'grey': .55, 'gamma': .72, 'mul': [1, .95, .88]}, 'dark': {'map': 'eyes/materials/brown_eye.png', 'grey': .6, 'gamma': .95}, 'hazel': {'map': 'eyes/materials/brownlight_eye.png', 'grey': .35, 'gamma': .9},
        'blue': {'map': 'eyes/materials/blue_eye.png', 'grey': .62, 'gamma': 1.1}, 'grey': {'map': 'eyes/materials/grey_eye.png', 'grey': .2}, 'green': {'map': 'eyes/materials/green_eye.png', 'grey': .4}, 'sea': {'map': 'eyes/materials/bluegreen_eye.png', 'grey': .6, 'gamma': 1.1}}
GREYBROW = {'grey': 1, 'mul': [.5, .49, .46], 'add': .38}


def brow(c):
    return {'grey': 1, 'mul': [q * .6 for q in c], 'add': [q * .45 for q in c]}


def short(colour, count=1100, **k):
    return {'colour': colour, 'count': count, 'top': .06, 'side': .03, 'lift': .2, 'thick': .011, 'fall': .16, 'wide': .017, **k}


def bun(colour, **k):
    return {'colour': colour, 'style': 'tied', 'count': 1300, 'wide': .02, 'mess': .25, **k}


def loose(colour, **k):
    return {'colour': colour, 'style': 'hang', 'count': 1000, 'wide': .022, 'mess': .1, **k}


WHITE, SILVER, GREY = [.8, .78, .74], [.72, .73, .75], [.5, .48, .46]
DARK, BLACK, BROWN, GINGER, SANDY, PALE = [.13, .085, .06], [.055, .045, .045], [.26, .16, .095], [.5, .2, .07], [.56, .4, .22], [.78, .68, .48]

PEOPLE = {
    'fenwright': lambda: person(M, .97, .42, .615, 'old_caucasian_male', muscle=.42, shape=None, seed=None, brow='eyebrow009', brow_tone={'grey': 1, 'mul': [.5, .49, .46], 'add': .42}, lash={'add': .25},
        hair=[short(WHITE, 1150, top=.072, side=.036, mess=.2, part=-.035)],
        clothes={'suit': g('male_elegantsuit01', {'fill': [.33, .25, .17], 'weave': 'tweed', 'pick': 'dark', 'keep': [[.347, .068, .435, .186]]}, rough=.95), 'shoes': SHOES}),
    # ---- the older residents
    'hesketh': lambda: person(W, .8, .78, .33, 'old_caucasian_female', seed=11, shape={'cheek/*-cheek-volume-incr': .6, 'head/head-round': .5, 'mouth/mouth-angles-up': .5}, eyes='blue', brow='eyebrow005', brow_tone=GREYBROW,
        skin_tone={'mul': [1.03, .95, .93]}, hair=[bun(GREY, bun=.042, knot=[0, .05, .1])],
        clothes={'blouse': blouse({'fill': [.72, .66, .56]}), 'skirt': skirt({'fill': [.2, .17, .2], 'weave': 'plain'}), 'shoes': BLACK_SHOES},
        extra={'apron': {'over': 'blouse', 'bib': False, 'fill': [.78, .74, .66], 'stripe': [[.32, .36, .48]], 'width': 30, 'off': .008}, 'shawl': {'over': 'blouse', 'fill': [.5, .07, .06], 'weave': 'knit', 'fall': .12}}),
    'tolliver': lambda: person(M, .74, .66, .7, 'old_caucasian_male', muscle=.72, seed=4, shape={'nose/nose-volume-incr': .4, 'chin/chin-width-incr': .4, 'neck/neck-scale-horiz-incr': .3}, eyes='grey', brow='eyebrow009', brow_tone=GREYBROW, skin_tone={'mul': [1, .93, .88]},
        hair=[short(GREY, 900, under=.075, side=.03, mess=.08)], beard=[{'colour': [.55, .53, .5], 'long': .042}], hairline=290,
        clothes={'sweater': sweater({'fill': [.2, .24, .3]}), 'trousers': g('cortu_cargo_pants', {'fill': [.25, .2, .14], 'weave': 'cord'}), 'boots': BOOTS, 'cap': g('jujube_newsboy_cap', {'fill': [.32, .09, .08], 'weave': 'tweed'}, size=512, grow=.003)},
        extra={'apron': {'over': 'sweater', **LEATHER, 'bib': False, 'hem': .17, 'off': .008}, 'stick': [{'from': [-.082, .02, .1], 'to': [-.085, .035, -.06], 'fill': [.75, .5, .1]}, {'from': [.082, .02, .1], 'to': [.085, .035, -.06], 'fill': [.6, .1, .08]}]}),
    'pike': lambda: person(M, .9, .3, .6, 'onlytheghosts_old_eurasian_male', muscle=.35, seed=8, shape={'head/head-fat-decr': .4, 'cheek/*-cheek-inner-decr': .4, 'nose/nose-scale-vert-incr': .4}, eyes='grey', brow='eyebrow008', brow_tone=GREYBROW,
        skin_tone={'mul': [.97, .95, .95], 'grey': .15}, hair=[short(WHITE, 800, top=.085, side=.06, lift=.1, mess=.14)],
        clothes={'coat': jacket({'fill': [.3, .31, .33], 'weave': 'plain'}, {'fill': [.55, .54, .5]}, {'fill': [.16, .16, .18]}), 'shoes': BLACK_SHOES},
        extra={'coat': {'fill': [.3, .31, .33], 'weave': 'plain', 'hem': -.12}, 'scarf': [{'fill': [.3, .34, .46], 'weave': 'knit'}]}),
    'thorne': lambda: person(W, .9, .55, .33, 'old_caucasian_female', seed=21, shape={'mouth/mouth-angles-up': .35, 'nose/nose-hump-incr': .4, 'head/head-oval': .4}, eyes='sea', brow='eyebrow006', brow_tone=GREYBROW,
        hair=[loose(SILVER, count=1250, drop=.04, under=.06, wide=.029)],
        clothes={'cardigan': jacket({'fill': [.1, .19, .4], 'weave': 'knit'}, {'fill': [.8, .78, .72]}, {'fill': [.25, .25, .28]}, grow=.011), 'skirt': skirt({'fill': [.28, .28, .31], 'weave': 'tweed'}, grow=.002), 'shoes': BLACK_SHOES, 'cap': knitcap({'fill': [.14, .17, .27]})}),
    'holm': lambda: person(M, .82, .6, .52, 'jartur69_old_slavic_male_with_genitals_and_beard', muscle=.6, seed=31, shape={'nose/nose-volume-incr': .5, 'eyes/*-eye-bag-incr': .5}, eyes='blue', brow='eyebrow009', brow_tone=GREYBROW,
        skin_tone={'mul': [.98, .8, .66]}, beard=[{'colour': [.78, .76, .72], 'count': 2000, 'long': .011, 'wide': .0055, 'lift': .5, 'curl': 0}],
        clothes={'oilskin': jacket({'fill': [.74, .5, .07], 'weave': 'oil', 'fold': 1.1}, {'fill': [.18, .2, .26], 'weave': 'knit'}, {'fill': [.2, .2, .17]}, rough=.38), 'boots': {**BOOTS, 'dye': [{'fill': [.09, .09, .09], 'weave': 'oil', 'flat': 1}], 'rough': .4}, 'cap': knitcap({'fill': [.13, .18, .28]})}),
    'penhallow': lambda: person(M, .74, .66, .42, 'middleage_caucasian_male', muscle=.7, skin_old=['skins/old_caucasian_male', 0.5], seed=14, shape={'forehead/forehead-scale-vert-decr': .3, 'eyes/*-eye-bag-incr': .4, 'nose/nose-width2-incr': .4}, eyes='sea', brow='eyebrow009', brow_tone=brow(BROWN),
        skin_tone={'mul': [1, .87, .78]}, beard=[{'colour': [.27, .18, .115], 'count': 1700, 'long': .062, 'thick': .014, 'wide': .012, 'curl': .003}],
        clothes={'sweater': sweater({'fill': [.5, .43, .31]}), 'trousers': g('cortu_cargo_pants', {'fill': [.17, .22, .25], 'weave': 'plain'}), 'boots': BOOTS, 'cap': knitcap({'fill': [.5, .07, .06]})}),
    'lindqvist': lambda: person(W, .72, .72, .4, 'middleage_caucasian_female', muscle=.56, skin_old=['skins/old_caucasian_female', 0.4], seed=18, shape={'cheek/*-cheek-volume-incr': .4, 'nose/nose-point-width-decr': .3}, eyes='grey', brow='eyebrow004', brow_tone=brow([.5, .45, .4]),
        hair=[bun([.45, .41, .37], bun=.045, knot=[0, .1, .05])],
        clothes={'blouse': blouse({'fill': [.42, .5, .56]}), 'skirt': skirt({'fill': [.25, .28, .33]}), 'shoes': BLACK_SHOES}, extra={'apron': {'over': 'blouse', 'bib': False, 'fill': [.82, .8, .75], 'off': .008}}),
    'vane': lambda: person(W, .74, .42, .5, 'onlytheghosts_old_eurasian_female', seed=27, shape={'nose/nose-hump-incr': .4, 'cheek/*-cheek-bones-incr': .5, 'mouth/mouth-scale-horiz-decr': .2}, eyes='grey', brow='eyebrow003', brow_tone=GREYBROW,
        hair=[bun([.6, .59, .58], bun=.034, knot=[0, .02, .105], mess=.05)],
        clothes={'blouse': blouse({'fill': [.56, .64, .76]}), 'skirt': skirt({'fill': [.13, .15, .22]}), 'shoes': BLACK_SHOES, 'glasses': round_glasses([.55, .55, .58])}, extra={'apron': {'over': 'blouse', 'bib': False, 'fill': [.88, .88, .88], 'off': .008, 'hem': -.1}}),
    'abernathy': lambda: person(W, .68, .5, .36, 'toigo_light_skin_female_freckles', skin_old=['skins/old_caucasian_female', 0.3], seed=35, shape={'mouth/mouth-angles-up': .5}, eyes='hazel', brow='eyebrow001', brow_tone=brow(BROWN),
        hair=[bun([.3, .17, .1], bun=.036, knot=[0, .0, .11], under=.075)],
        clothes={'sweater': sweater({'fill': [.13, .18, .32]}), 'trousers': g('toigo_wool_pants', {'fill': [.12, .14, .2], 'weave': 'plain', 'flat': 1}), 'boots': BOOTS, 'cap': g('jujube_newsboy_cap', {'fill': [.12, .17, .32], 'weave': 'plain'}, size=512, grow=.003)},
        extra={'shawl': {'over': 'sweater', 'fill': [.8, .58, .06], 'weave': 'oil', 'rough': .55, 'fall': .29, 'wide': .2, 'closed': 1, 'off': .018}, 'scarf': [{'fill': [.8, .58, .06], 'weave': 'oil', 'rough': .55, 'thick': .016}]}),
    'quist': lambda: person(W, .64, .5, .42, 'middleage_african_female', race={'african': .6, 'caucasian': .4}, seed=42, shape={'mouth/mouth-angles-up': .45}, eyes='dark', brow='eyebrow001', skin_tone={'gamma': .78, 'mul': [1.04, .98, .92]},
        hair=[bun([.085, .055, .045], bun=.055, knot=[0, .08, .07], curl=.0025, turns=4, count=1500, wound=150, wide=.012)],
        clothes={'blouse': blouse({'fill': [.6, .33, .14]}), 'skirt': skirt({'fill': [.25, .17, .12], 'weave': 'tweed'}), 'shoes': SHOES}, extra={'apron': {'over': 'blouse', 'bib': False, 'fill': [.66, .58, .44], 'off': .008}}),
    'vale': lambda: person(M, .7, .36, .7, 'middleage_caucasian_male', muscle=.45, skin_old=['skins/old_caucasian_male', 0.45], seed=52, shape={'nose/nose-scale-vert-incr': .4, 'head/head-fat-decr': .3}, eyes='green', brow='eyebrow008', brow_tone=brow(BROWN), skin_tone={'mul': [1.04, .86, .78]},
        hair=[short([.34, .22, .13], 1200, top=.085, mess=.28, side=.04)],
        clothes={'jacket': jacket({'fill': [.48, .41, .25], 'weave': 'plain'}, {'fill': [.72, .7, .62], 'check': [[.45, .5, .4]]}, {'fill': [.33, .29, .2], 'weave': 'plain'}), 'boots': BOOTS, 'glasses': round_glasses([.34, .19, .08])}),
    'reed': lambda: person(M, .7, .34, .72, 'middleage_caucasian_male', muscle=.55, skin_old=['skins/old_caucasian_male', 0.4], seed=61, shape={'head/head-fat-decr': .4, 'nose/nose-hump-incr': .4, 'chin/chin-prominent-incr': .3}, eyes='hazel', brow='eyebrow004', brow_tone=brow(BROWN), skin_tone={'mul': [1, .9, .81]},
        hair=[short([.2, .14, .09], 650, under=.075, side=.05)],
        clothes={'shirt': shirt({'fill': [.33, .39, .24], 'check': [[.2, .25, .15], [.6, .58, .4]]}, {'fill': [.27, .22, .16], 'weave': 'plain'}), 'boots': BOOTS, 'hat': g('fedora01', {'fill': [.32, .26, .17], 'weave': 'plain'}, size=512, grow=.004, brim=.42)}),
    'osei': lambda: person(M, .56, .48, .55, 'young_african_male', race='african', muscle=.6, seed=72, shape={'mouth/mouth-angles-up': .6, 'cheek/*-cheek-volume-incr': .4, 'head/head-fat-incr': .3}, eyes='dark', brow='eyebrow008', skin_tone={'gamma': .88},
        clothes={'shirt': shirt({'fill': [.55, .6, .68], 'check': [[.25, .3, .42], [.75, .72, .66]]}, {'fill': [.17, .17, .2], 'weave': 'plain'}), 'boots': BOOTS},
        extra={'apron': {'over': 'shirt', **LEATHER, 'top': .06}, 'stick': [{'from': [.08, .018, .1], 'to': [.084, .03, -.05], 'fill': [.45, .28, .14]}]}),
    # ---- the younger ones
    'ambrose': lambda: person(W, .5, .45, .46, 'toigo_light_skin_female_ginger', seed=81, shape={'mouth/mouth-angles-up': .6}, eyes='green', brow='eyebrow001', brow_tone=brow(GINGER),
        hair=[bun([.52, .23, .09], bun=.046, knot=[0, .09, .06], mess=.6)],
        clothes={'overalls': g('male_worksuit01', {'fill': [.45, .37, .17], 'weave': 'plain', 'pick': 'blue', 'spatter': [[.2, .45, .6], [.75, .25, .15], [.9, .85, .7], [.2, .45, .3]]}, {'fill': [.78, .73, .62], 'pick': 'notblue', 'only': [[.3, .0, .7, .36]]}), 'boots': BOOTS},
        extra={'stick': [{'from': [-.07, .1, .17], 'to': [.06, .16, .12], 'fill': [.8, .55, .1]}]}),
    'brandt': lambda: person(M, .47, .58, .6, 'young_caucasian_male', muscle=.66, seed=95, shape={'chin/chin-width-incr': .3, 'mouth/mouth-angles-up': .25}, eyes='brown', brow='eyebrow008', brow_tone=brow(DARK), skin_tone={'mul': [1, .95, .9]},
        hair=[short([.17, .1, .065], 1500, top=.07, side=.04, curl=.007, turns=2.2, wide=.014, lift=.6, thick=.02, mess=.5)],
        clothes={'shirt': shirt({'fill': [.66, .55, .4]}, {'fill': [.23, .19, .14], 'weave': 'plain'}), 'boots': BOOTS}, extra={'apron': {'over': 'shirt', **LEATHER, 'top': .06}, 'goggles': {}}),
    'ashworth': lambda: person(M, .47, .45, .5, 'toigo_light_skin_male_freckles', seed=102, shape={'mouth/mouth-angles-up': .6, 'ears/*-ear-wing-incr': .4}, eyes='green', brow='eyebrow008', brow_tone=brow(SANDY),
        hair=[short(SANDY, 1400, top=.08, side=.045, mess=.4, lift=.3)],
        clothes={'jumper': jumper({'fill': [.33, .4, .2], 'weave': 'knit'}, {'fill': [.3, .25, .2], 'weave': 'cord'}), 'boots': SHOES}),
    'moreau': lambda: person(M, .47, .28, .68, 'young_caucasian_male2', muscle=.35, seed=113, shape={'head/head-fat-decr': .35, 'nose/nose-scale-vert-incr': .3}, eyes='brown', brow='eyebrow001', brow_tone=brow(DARK),
        hair=[short(DARK, 1300, top=.085, side=.05, over=.6, back=.1, lift=.12)],
        clothes={'jumper': jumper({'fill': [.16, .22, .31], 'weave': 'knit'}, {'fill': [.14, .14, .17], 'weave': 'plain'}), 'shoes': BLACK_SHOES, 'glasses': round_glasses([.25, .24, .25])},
        extra={'scarf': [{'fill': [.13, .37, .17], 'weave': 'knit', 'end': .42, 'over': 'jumper'}]}),
    'park': lambda: person(W, .47, .36, .42, 'young_asian_female', race='asian', seed=124, eyes='dark', brow='eyebrow010', hair=[loose(BLACK, count=1250, wide=.024, drop=.03, bangs=.8, fringe=.058)],
        clothes={'coat': jacket({'fill': [.1, .1, .13], 'weave': 'plain'}, {'fill': [.5, .5, .54]}, {'fill': [.13, .13, .16], 'weave': 'plain'}), 'boots': BOOTS},
        extra={'coat': {'fill': [.1, .1, .13], 'weave': 'plain', 'hem': -.05}, 'stick': [{'from': [.073, .025, .08], 'to': [.08, .035, -.05], 'fill': [.75, .5, .1]}]}),
    'sandoval': lambda: person(W, .47, .46, .4, 'cutoff3d_indian_female_skin', skin_tone={'mul': [.9, .76, .66]}, race={'asian': .3, 'caucasian': .7}, seed=137, shape={'eyes/*-eye-scale-incr': .2}, eyes='dark', brow='eyebrow001',
        hair=[bun(BLACK, bun=.045, knot=[0, .09, .07], mess=.7)],
        clothes={'cardigan': jacket({'fill': [.42, .24, .33], 'weave': 'knit'}, {'fill': [.8, .78, .74]}, {'fill': [.22, .22, .27]}), 'shoes': SHOES, 'glasses': round_glasses([.5, .36, .16])},
        extra={'stick': [{'from': [-.065, .09, .18], 'to': [.055, .135, .13], 'fill': [.8, .55, .1]}, {'from': [.065, .085, .17], 'to': [-.045, .145, .14], 'fill': [.15, .3, .5]}]}),
    'crane': lambda: person(W, .47, .38, .38, 'toigo_light_skin_female_freckles', seed=148, shape={'eyes/*-eye-scale-incr': .2}, eyes='blue', brow='eyebrow010', brow_tone=brow([.6, .48, .32]), skin_tone={'mul': [1.03, 1.02, 1.02]},
        hair=[loose(PALE, count=1250, wide=.025, drop=.045, bangs=.3, fringe=.045)],
        clothes={'sweater': sweater({'fill': [.24, .42, .27]}), 'skirt': skirt({'fill': [.33, .28, .25], 'weave': 'tweed'}), 'shoes': BOOTS},
        extra={'scarf': [{'fill': [.62, .2, .14], 'weave': 'knit', 'end': .36, 'over': 'sweater'}, {'fill': [.8, .62, .25], 'weave': 'knit', 'stripe': [[.3, .35, .45]], 'width': 60}, {'fill': [.25, .35, .5], 'weave': 'knit'}]}),
    'dagny': lambda: person(W, .47, .38, .32, 'young_caucasian_female', seed=153, glitter=[[250, 240, 255], [215, 170, 250], [255, 225, 160]], shape={'mouth/mouth-angles-up': .5, 'chin/chin-triangle': .4}, eyes='hazel', brow='eyebrow002', brow_tone=brow(DARK),
        hair=[loose([.1, .06, .08], count=1250, wide=.025, drop=.0, tips=[.42, .1, .55], part=.02, bangs=.4, fringe=.045)],
        clothes={'jacket': jacket({'fill': [.09, .09, .11], 'weave': 'leather'}, {'fill': [.5, .2, .55], 'stripe': [[.1, .1, .12]], 'width': 26}, {'fill': [.15, .15, .2], 'weave': 'denim'}, rough=.6), 'boots': BOOTS}),
}


def recipe(who):
    R = copy.deepcopy(PEOPLE[who]())
    if who == 'fenwright':
        R['shape'] = {'mouth/mouth-angles-up': .75, 'mouth/mouth-laugh-lines-out': .3, 'eyes/*-eye-bag-incr': .5, 'ears/*-ear-scale-incr': .45, 'ears/*-ear-lobe-incr': .5, 'nose/nose-hump-incr': .35,
                      'head/head-oval': .4, 'cheek/*-cheek-bones-incr': .3, 'head/head-fat-decr': .25}
    L = R['look']
    R['parts'] = [['eyes', 'Eyes', 'eyes/high-poly'], ['brows', 'Eyebrows', L['brows']['from']], ['lashes', 'Eyelashes', L['lashes']['from']], ['teeth', 'Teeth', L['teeth']]]
    R['parts'] += [['hair', 'Hair', h['from']] for h in L['hair'] if 'from' in h]
    R['parts'] += [[k, 'Clothes', c['from']] for k, c in L['clothes'].items()]
    R.setdefault('hairline', 0 if R['body']['gender'] > .5 and R['body']['age'] > .6 else 285 if R['body']['gender'] < .5 else 258)
    top = ' '.join(c['from'] for c in L['clothes'].values())
    if 'vest' not in L['extra'] and ('female_elegantsuit01' in top or 'casualsuit05' in top or 'casualsuit03' in top):
        L['extra']['vest'] = {'fill': L.pop('vest', [.8, .78, .73])}
    R['ground'] = [k for k in L['clothes'] if k in ('shoes', 'boots')]
    R['skin_relief'] = 3.0
    return R
