/// Small scenes of stick figures as data (`r3-doodles` D6): who, in which
/// pose, joined to what. Where a hand or a seat comes to lie is worked out from
/// the figures' joints and the drawings' own outlines, so a scene knows kinds
/// of drawings and no drawing's measures.
///
/// A scene is measured in figures: one standing is 1 tall, the ground is y 0
/// and y grows downward.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'art_shape.dart';
import 'figures.dart';
import 'library.dart';
import 'model.dart';
import 'mulberry.dart';
import 'spec.dart';

/// Where something of a scene is: a place [at] on [of], or a point of its own
/// ground when [of] is null.
///
/// Places on a figure: `hand`, `hand2`, `hands`, `head`, `crown`, `neck`,
/// `seat`, `back`, `foot`, `feet`, `ground`. On a drawing: `seat` (the best
/// place to sit), `top`, `bottom`, `left` and `right` with how far along
/// (`top.3`), `mid`, `nose`, `ground`.
class Spot {
  const Spot(this.of, this.at, [this.dx = 0, this.dy = 0]);
  const Spot.free(this.dx, [this.dy = 0]) : of = null, at = '';

  final String? of;
  final String at;
  final double dx, dy;
}

sealed class Part {
  const Part(this.name, this.on, this.mine);

  final String name;

  /// Where its own place [mine] comes to lie.
  final Spot on;
  final String mine;
}

/// A drawing. [want]: ids, or `#group`; the first one's look does not matter.
/// [big]: its longer side. [solid]: it hides what was drawn before it.
class Thing extends Part {
  const Thing(String name, this.want, this.big, Spot on, {String mine = 'ground', this.turn = 0, this.solid = false, this.flip = false}) : super(name, on, mine);

  final List<String> want;
  final double big, turn;
  final bool solid, flip;
}

/// A figure. [hand] and [hand2] reach for a place, whatever the pose says.
class Who extends Part {
  const Who(String name, this.pose, Spot on, {String mine = 'ground', this.flip = false, this.face, this.hats = const [], this.hand, this.hand2}) : super(name, on, mine);

  final String pose;
  final bool flip;
  final Face? face;

  /// One of them (none named: any everyday one).
  final List<Hat> hats;
  final Spot? hand, hand2;
}

/// What the pen adds: `rope`, `rod`, `string`, `pencil`, `ladder`, `flag`,
/// `moustache`, `dizzy`, `sweat`, `puff`, `dream`, `drops`, `bang`, `love`,
/// `dashes`, `floor`, `rain`, `crown`.
class Mark extends Part {
  const Mark(this.kind, Spot on, [this.to]) : super('', on, '');

  final String kind;
  final Spot? to;
}

/// What a scene needs of the drawing it plays with on the page.
enum Host { top, face, side, below, paper }

class Scene {
  const Scene(this.id, this.parts, {this.host, this.shows = const {}, this.quiet = false, this.wild = false});

  final String id;
  final List<Part> parts;

  /// It plays with a drawing already on the page, called `it`.
  final Host? host;

  /// What it says besides its poses and drawings.
  final Set<String> shows;

  /// Fit for a poem; or only for a page that is in a good mood.
  final bool quiet, wild;

  /// Everything it says by itself; its drawings are asked one by one.
  Set<String> get says => {
    ...shows,
    for (final p in parts.whereType<Who>()) ...Pose.all[p.pose]!.shows,
  };
}

const _sweets = ['birthday-cake', 'cupcake', 'pudding', 'pancakes', 'ice-cream', 'burger', 'watermelon', 'pumpkin', 'pineapple'];
const _heavy = ['elephant', 'hippo', 'cat', 'pig', 'cow-smile', 'sheep', 'frog', 'hen', 'koala', 'teddy', 'seal', 'monster', 'penguin'];
const _round = ['basketball', 'ball-baseball', 'pumpkin', 'orange', 'earth', 'stone', 'lemon', 'cookie', 'doughnut'];
const _fruit = ['apple', 'pear', 'orange', 'lemon', 'strawberry', 'tomato', 'egg-cup', 'persimmon', 'star-open', 'heart-line'];
const _pets = ['dog', 'cat', 'duck', 'snail', 'crocodile', 'tortoise', 'pig', 'hedgehog', 'crab', 'lamb', 'chick'];
const _mounts = ['snail', 'tortoise', 'horse', 'pig', 'camel', 'whale', 'rocking-horse', 'elephant', 'dolphin', 'donkey', 'sheep', 'polar-bear'];
const _flowers = ['daisy-stem', 'tulip', 'sunflower-small', 'rose-stem', 'seedling-small', 'pot-plant', 'cactus'];
const _caught = ['boot', 'sock', 'fish-striped', 'starfish', 'goldfish', 'octopus-happy', 'key', 'teapot', 'star-open', 'crab'];
const _seats = ['stump', 'mushroom', 'bucket', 'pumpkin', 'suitcase', 'sofa', 'treasure-chest', 'gift'];

const List<Scene> allScenes = [
  // ------------------------------------------------------ with their own things
  Scene('cake-carry', [
    Thing('it', _sweets, 0.72, Spot.free(0, -0.56)),
    Who('a', 'carry', Spot.free(-0.56), hand: Spot('it', 'bottom.2'), hand2: Spot('it', 'left.8')),
    Who('b', 'carry', Spot.free(0.56), flip: true, hand: Spot('it', 'bottom.8'), hand2: Spot('it', 'right.8')),
  ]),
  Scene('squashed-flat', [
    Who('a', 'squashed', Spot.free(0)),
    Thing('it', _heavy, 0.95, Spot('a', 'back', 0.24, 0.04), solid: true),
    Mark('dizzy', Spot('a', 'head', -0.02, -0.24)),
  ], wild: true),
  Scene('strong-one', [
    Who('a', 'lift', Spot.free(0), hand: Spot('it', 'right.8'), hand2: Spot('it', 'left.8')),
    Thing('it', _heavy, 0.7, Spot('a', 'crown', 0, -0.07)),
    Mark('sweat', Spot('a', 'head', 0.3, 0.02)),
  ], shows: {'strong', 'heavy', 'muscle'}),
  Scene('balloon-away', [
    Thing('it', ['balloon', 'heart-line', 'paper-lantern', 'moon-asleep', 'jellyfish'], 0.62, Spot.free(0.3, -1.5)),
    Who('a', 'hang', Spot.free(0, -0.25), hand: Spot('it', 'bottom.5', -0.08, 0.2), hand2: Spot('a', 'neck', -0.3, -0.22)),
    Mark('string', Spot('it', 'bottom.5'), Spot('a', 'hand')),
  ], shows: {'fly'}),
  Scene('push-on', [
    Thing('it', ['elephant', 'snail', 'stone', 'cheese', 'car-small', 'pumpkin', 'whale', 'sofa', 'shell'], 0.95, Spot.free(0.72)),
    Who('a', 'push', Spot.free(-0.3), hand: Spot('it', 'left.5'), hand2: Spot('it', 'left.6')),
    Mark('puff', Spot('a', 'foot2', -0.15, -0.02)),
  ]),
  Scene('pull-along', [
    Who('a', 'pull', Spot.free(-0.75)),
    Thing('it', ['elephant', 'donkey', 'train', 'pig', 'cow', 'jeep', 'hippo', 'anchor', 'fridge'], 0.95, Spot.free(0.72)),
    Mark('rope', Spot('a', 'hand'), Spot('it', 'left.5')),
    Mark('sweat', Spot('a', 'head', -0.28, 0)),
  ]),
  Scene('tug-of-war', [
    Who('a', 'pull', Spot.free(-0.62)),
    Who('b', 'pull', Spot.free(0.62), flip: true),
    Mark('rope', Spot('a', 'hand'), Spot('b', 'hand')),
  ], shows: {'rope', 'fight'}),
  Scene('pencil-duel', [
    Who('a', 'fence', Spot.free(-0.62), hats: [Hat.bandana, Hat.tuft, Hat.top]),
    Who('b', 'fence', Spot.free(0.62), flip: true, hats: [Hat.curls, Hat.crown, Hat.pigtails]),
    Mark('pencil', Spot('a', 'hand'), Spot('a', 'hand', 0.27, -0.27)),
    Mark('pencil', Spot('b', 'hand'), Spot('b', 'hand', -0.27, -0.25)),
    Mark('bang', Spot.free(0, -1.08)),
  ], shows: {'pencil', 'pen'}, wild: true),
  Scene('kite-run', [
    Who('a', 'run', Spot.free(0.3), hand2: Spot('a', 'neck', -0.3, -0.06)),
    Thing('it', ['kite', 'kite', 'star-open', 'fish-striped', 'butterfly', 'paper-plane'], 0.5, Spot.free(-0.78, -0.98)),
    Mark('string', Spot('it', 'bottom.6'), Spot('a', 'hand2')),
  ], shows: {'wind', 'kite'}),
  Scene('dog-walk', [
    Who('a', 'walk', Spot.free(-0.55)),
    Thing('it', _pets, 0.5, Spot.free(0.45)),
    Mark('rope', Spot('a', 'hand2'), Spot('it', 'left.35')),
  ]),
  Scene('good-book', [
    Thing('seat', _seats, 0.5, Spot.free(0)),
    Who('a', 'read', Spot('seat', 'seat'), mine: 'seat', hand: Spot('a', 'neck', 0.3, 0.12), hand2: Spot('a', 'neck', 0.24, 0.17)),
    Thing('it', ['book-open'], 0.34, Spot('a', 'hands', 0.05, 0.06), turn: -14),
  ], quiet: true),
  Scene('boat-fishing', [
    Thing('boat', ['rowing-boat', 'paper-boat', 'banana', 'shell', 'hat'], 0.95, Spot.free(0)),
    Who('a', 'fish', Spot('boat', 'seat', 0, 0.02), mine: 'seat', hats: [Hat.cap, Hat.bandana, Hat.beret]),
    Thing('it', _caught, 0.26, Spot('a', 'hand', 0.66, 0.5), mine: 'top.5'),
    Mark('rod', Spot('a', 'hand'), Spot('it', 'top.5')),
  ], quiet: true, shows: {'fish', 'fishing', 'boat', 'sea', 'water'}),
  Scene('on-the-ball', [
    Thing('ball', _round, 0.55, Spot.free(0)),
    Who('a', 'dance', Spot('ball', 'top.5', 0, 0.02), mine: 'foot2'),
    Thing('it', ['umbrella'], 0.42, Spot('a', 'hand2', -0.01, 0.03), mine: 'bottom.5', turn: -16),
  ], wild: true),
  Scene('juggler', [
    Who('a', 'cheer', Spot.free(0), hats: [Hat.top, Hat.party, Hat.curls]),
    Thing('x', _fruit, 0.22, Spot.free(-0.5, -1.16)),
    Thing('y', _fruit, 0.22, Spot.free(0, -1.5)),
    Thing('z', _fruit, 0.22, Spot.free(0.5, -1.2)),
    Mark('dashes', Spot.free(-0.34, -1.38), Spot.free(0.34, -1.4)),
  ]),
  Scene('big-hat', [
    Who('a', 'walk', Spot.free(0), face: Face.smirk, hats: [Hat.none]),
    Thing('it', ['wizard-hat', 'party-hat', 'hat', 'woolly-hat', 'teapot', 'snail', 'pineapple', 'cactus', 'bucket'], 0.56, Spot('a', 'crown', 0, 0.06), solid: true),
  ], shows: {'hat'}),
  Scene('chased', [
    Who('a', 'run', Spot.free(0.5), face: Face.worry),
    Thing('it', ['crab', 'bee', 'ghost', 'chick', 'ladybird', 'monster', 'virus', 'hen', 'octopus-happy'], 0.46, Spot.free(-0.5, -0.04)),
    Mark('puff', Spot('a', 'foot2', -0.1, 0.04)),
  ], wild: true, shows: {'afraid', 'fear'}),
  Scene('rider', [
    Thing('it', _mounts, 0.95, Spot.free(0)),
    Who('a', 'ride', Spot('it', 'seat', 0, 0.03), mine: 'seat', hats: [Hat.cap, Hat.crown, Hat.tuft, Hat.pigtails]),
    Mark('dashes', Spot.free(-0.62, -0.4), Spot.free(-0.9, -0.42)),
  ]),
  Scene('soft-bed', [
    Thing('it', ['sofa', 'bread', 'croissant-small', 'wind-cloud', 'whale', 'hot-dog', 'bench', 'book-open', 'fog-bank'], 1.05, Spot.free(0)),
    Who('a', 'sleep', Spot('it', 'top.5', 0, 0.0), mine: 'seat'),
    Mark('dream', Spot('a', 'head', -0.02, -0.28)),
  ], quiet: true),
  Scene('behind-it', [
    Who('a', 'peek', Spot.free(-0.34)),
    Thing('it', ['cactus', 'pumpkin', 'pot-plant', 'christmas-tree', 'snowman', 'bin', 'mushroom', 'suitcase', 'teapot'], 0.72, Spot.free(0.06, 0.03), solid: true),
  ]),
  Scene('wall-painter', [
    Who('a', 'paint', Spot.free(-0.36), hats: [Hat.beret], hand: Spot('it', 'left.6', -0.1, 0)),
    Thing('it', ['rainbow', 'heart-in-heart', 'star-double', 'sun-drawn', 'circle-flower', 'swirl', 'house', 'fish-striped'], 0.66, Spot.free(0.46, -0.4)),
    Mark('pencil', Spot('a', 'hand'), Spot('it', 'left.6')),
  ], shows: {'colours', 'brush'}),
  Scene('thirsty-flower', [
    Who('a', 'carry', Spot.free(-0.44)),
    Thing('can', ['watering-can'], 0.36, Spot('a', 'hand', 0.06, 0.06), mine: 'mid', turn: -4),
    Thing('it', _flowers, 0.62, Spot.free(0.56)),
    Mark('drops', Spot('it', 'top.3', -0.06, -0.1)),
  ], quiet: true, shows: {'garden', 'water', 'plant'}),
  Scene('say-cheese', [
    Who('a', 'kneel', Spot.free(-0.6), hand: Spot('a', 'neck', 0.3, -0.06), hand2: Spot('a', 'neck', 0.24, -0.03)),
    Thing('cam', ['camera'], 0.25, Spot('a', 'neck', 0.33, -0.1), mine: 'mid', solid: true),
    Thing('it', ['cat', 'flamingo', 'eiffel', 'pisa', 'snowman', 'peacock', 'cactus', 'penguin', 'ghost', 'pineapple'], 0.8, Spot.free(0.56)),
  ], shows: {'photo', 'photos'}),
  Scene('star-picker', [
    Mark('ladder', Spot.free(0.06), Spot.free(0.16, -1.05)),
    Who('a', 'reach', Spot.free(0.08, -0.56), mine: 'foot', hand: Spot('it', 'bottom.4')),
    Thing('it', ['star-open', 'star-line', 'apple', 'moon-asleep', 'bulb', 'heart-line', 'sun-calm', 'planet'], 0.42, Spot.free(0.36, -1.66)),
  ], quiet: true, shows: {'ladder', 'star'}),
  Scene('hurdle', [
    Thing('it', ['cactus', 'hedgehog', 'candle', 'fence', 'egg-cup', 'snail', 'bucket', 'sandcastle'], 0.48, Spot.free(0)),
    Who('a', 'jump', Spot('it', 'top.5', 0, -0.05)),
    Mark('dashes', Spot.free(-0.5, -0.3), Spot.free(-0.2, -0.72)),
  ]),
  Scene('for-you', [
    Who('a', 'carry', Spot.free(-0.5), hand: Spot('it', 'bottom.3'), hand2: Spot('it', 'left.7')),
    Thing('it', ['gift', 'rose-stem', 'teddy', 'cupcake', 'trophy', 'tulip'], 0.36, Spot('a', 'hands', 0.14, 0.02)),
    Who('b', 'cheer', Spot.free(0.56), flip: true),
    Mark('love', Spot.free(0.06, -1.06)),
  ], shows: {'gift', 'thanks', 'love', 'friend'}),
  Scene('two-dancing', [
    Who('a', 'dance', Spot.free(-0.42)),
    Who('b', 'dance', Spot.free(0.42), flip: true),
    Thing('it', ['note-pair', 'note-single', 'notes-flying'], 0.26, Spot.free(0, -1.06)),
  ], shows: {'music', 'dance', 'friend'}),
  Scene('clean-sweep', [
    Who('a', 'walk', Spot.free(-0.1), hand: Spot('a', 'neck', 0.27, 0.2), hand2: Spot('a', 'neck', 0.2, 0.06)),
    Thing('it', ['broom'], 0.86, Spot.free(0.24, 0.02), mine: 'bottom.3', turn: -76),
    Mark('puff', Spot.free(0.56, -0.04)),
    Thing('dirt', ['stars-three', 'seeds', 'maple-leaf', 'hearts-two', 'sock'], 0.24, Spot.free(0.86)),
  ]),
  Scene('upside-down', [
    Thing('it', ['table', 'stump', 'drum-snare', 'treasure-chest', 'pancakes', 'toaster'], 0.62, Spot.free(0)),
    Who('a', 'handstand', Spot('it', 'seat', 0, 0.01), hats: [Hat.none, Hat.tuft]),
  ], wild: true),
  Scene('under-the-mushroom', [
    Thing('it', ['mushroom', 'palm', 'umbrella', 'tree'], 1.25, Spot.free(0.2)),
    Who('a', 'meditate', Spot.free(-0.2)),
  ], quiet: true),
  Scene('free-kick', [
    Who('a', 'kick', Spot.free(-0.4)),
    Thing('it', ['basketball', 'ball-baseball', 'lemon', 'pumpkin', 'virus', 'cookie', 'earth'], 0.28, Spot('a', 'foot', 0.46, -0.16)),
    Mark('dashes', Spot('a', 'foot', 0.08, -0.06), Spot('a', 'foot', 0.27, -0.2)),
  ]),
  Scene('film-night', [
    Thing('seat', ['sofa', 'chair', 'bench'], 0.86, Spot.free(0)),
    Who('a', 'sit', Spot('seat', 'mid', -0.04, 0.0), mine: 'seat', hand: Spot('a', 'neck', 0.27, 0.12)),
    Thing('it', ['popcorn', 'juice', 'ice-cream', 'hot-dog', 'cup', 'cat'], 0.27, Spot('a', 'hand', 0.02, 0.04)),
  ], quiet: true),
  Scene('shopping', [
    Thing('cart', ['trolley'], 0.72, Spot.free(0.42)),
    Thing('it', ['cat', 'penguin', 'pineapple', 'cactus', 'duck', 'octopus-happy', 'teddy', 'snowman'], 0.46, Spot('cart', 'mid', 0.04, -0.06)),
    Who('a', 'push', Spot.free(-0.34), face: Face.grin, hand: Spot('cart', 'left.2'), hand2: Spot('cart', 'left.2')),
  ], shows: {'shop', 'market', 'shopping'}),
  Scene('human-tower', [
    Who('a', 'stand', Spot.free(0), face: Face.strain, hats: [Hat.none], hand: Spot('b', 'foot'), hand2: Spot('a', 'neck', -0.22, -0.02)),
    Who('b', 'stand', Spot('a', 'crown', 0, 0.01), hats: [Hat.none], hand: Spot('c', 'foot', 0, 0.02), hand2: Spot('b', 'neck', -0.3, 0.1)),
    Who('c', 'cheer', Spot('b', 'crown', 0, 0.01)),
  ], wild: true, shows: {'tower', 'friend'}),
  Scene('banana-slip', [
    Who('a', 'slip', Spot.free(-0.1, -0.1)),
    Thing('it', ['banana'], 0.3, Spot('a', 'foot2', 0.2, 0.2)),
    Mark('bang', Spot('a', 'seat', -0.05, 0.2)),
  ], wild: true),
  Scene('two-under-one', [
    Who('a', 'walk', Spot.free(-0.2), hand2: Spot('it', 'bottom.5')),
    Who('b', 'walk', Spot.free(0.28), flip: false, hand: Spot('b', 'neck', -0.14, 0.2)),
    Thing('it', ['umbrella'], 1.0, Spot('a', 'neck', 0.24, -0.02), mine: 'bottom.5'),
    Mark('rain', Spot.free(0, -1.5)),
  ], quiet: true, shows: {'rain', 'umbrella', 'friend', 'weather'}),
  Scene('street-music', [
    Who('a', 'lean', Spot.free(0), face: Face.calm, hats: [Hat.top, Hat.cap, Hat.curls], hand: Spot('it', 'mid', 0.02, 0), hand2: Spot('it', 'mid', -0.04, 0.03)),
    Thing('it', ['trumpet', 'saxophone', 'flute', 'violin'], 0.4, Spot('a', 'neck', 0.3, 0.08), mine: 'mid'),
    Thing('n', ['notes-flying', 'note-pair'], 0.34, Spot.free(0.55, -0.98)),
  ], quiet: true, shows: {'music', 'song'}),
  Scene('flying-pancake', [
    Who('a', 'carry', Spot.free(0), hats: [Hat.chef], hand: Spot('pan', 'left.2', 0.04, 0)),
    Thing('pan', ['egg-pan'], 0.5, Spot('a', 'hand', 0.22, 0.04), mine: 'mid', flip: true),
    Thing('it', ['cookie', 'fish-striped', 'star-open', 'croissant-small', 'sock'], 0.28, Spot('pan', 'top.3', 0, -0.42)),
    Mark('dashes', Spot('pan', 'top.3', 0, -0.08), Spot('pan', 'top.3', 0, -0.34)),
  ], shows: {'cook', 'kitchen', 'egg'}),
  Scene('sea-captain', [
    Thing('it', ['paper-boat', 'rowing-boat'], 1.05, Spot.free(0)),
    Who('a', 'wave', Spot('it', 'seat', 0, 0.06), hats: [Hat.bandana, Hat.top]),
    Mark('floor', Spot.free(0, 0.04)),
  ], shows: {'boat', 'sea', 'pirate', 'harbour'}),
  Scene('her-majesty', [
    Who('a', 'bow', Spot.free(-0.55)),
    Thing('it', ['cat', 'hen', 'frog', 'duck', 'koala', 'hedgehog', 'teddy'], 0.62, Spot.free(0.5)),
    Mark('crown', Spot('it', 'seat')),
  ], shows: {'king', 'queen', 'crown'}),
  Scene('message-by-snail', [
    Thing('it', ['snail', 'tortoise', 'duck', 'pig'], 0.6, Spot.free(0.3)),
    Thing('mail', ['envelope'], 0.3, Spot('it', 'seat', 0, 0.02)),
    Who('a', 'wave', Spot.free(-0.42)),
  ], shows: {'letter (mail)', 'message', 'send', 'mail', 'write'}),

  // ------------------------------------------ with a drawing that is there already
  Scene('on-top', [Who('a', 'sit', Spot('it', 'seat', 0, 0.02), mine: 'seat')], host: Host.top, quiet: true),
  Scene('nap-on-top', [
    Who('a', 'sleep', Spot('it', 'seat', 0, 0), mine: 'seat'),
    Mark('dream', Spot('a', 'head', -0.02, -0.28)),
  ], host: Host.top, quiet: true),
  Scene('fishing-from-it', [
    Who('a', 'fish', Spot('it', 'seat', 0.02, 0.02), mine: 'seat', hats: [Hat.cap, Hat.bandana]),
    Thing('catch', _caught, 0.24, Spot('it', 'right.5', 0.28, 0), mine: 'top.5'),
    Mark('rod', Spot('a', 'hand'), Spot('catch', 'top.5')),
  ], host: Host.top, quiet: true, shows: {'fish', 'fishing', 'sea'}),
  Scene('conquered', [
    Who('a', 'cheer', Spot('it', 'seat', 0, 0.01), hand: Spot('a', 'neck', 0.27, -0.24)),
    Mark('flag', Spot('a', 'hand', 0, 0.16), Spot('a', 'hand', 0.03, -0.42)),
  ], host: Host.top, wild: true, shows: {'flag', 'mountain', 'country'}),
  Scene('quarrel-on-top', [
    Who('a', 'fence', Spot('it', 'seat', -0.6, 0)),
    Who('b', 'fence', Spot('it', 'seat', 0.6, 0), flip: true),
    Mark('pencil', Spot('a', 'hand'), Spot('a', 'hand', 0.27, -0.27)),
    Mark('pencil', Spot('b', 'hand'), Spot('b', 'hand', -0.27, -0.25)),
  ], host: Host.paper, wild: true, shows: {'pencil', 'pen'}),
  Scene('moustache-made', [
    Mark('moustache', Spot('it', 'nose')),
    Who('a', 'paint', Spot('it', 'ground.r', 0.3), flip: true, hats: [Hat.beret, Hat.tuft, Hat.cap], hand: Spot('it', 'nose', 0.3, 0.08)),
    Mark('pencil', Spot('a', 'hand'), Spot('it', 'nose', 0.12, 0.02)),
  ], host: Host.face, wild: true, shows: {'moustache', 'beard'}),
  Scene('moustache-by-ladder', [
    Mark('moustache', Spot('it', 'nose')),
    Mark('ladder', Spot('it', 'ground.r', 0.36), Spot('it', 'nose', 0.5, -0.12)),
    Who('a', 'paint', Spot('it', 'nose', 0.5, 0.56), mine: 'foot', flip: true, hats: [Hat.beret, Hat.pigtails, Hat.curls], hand: Spot('it', 'nose', 0.28, 0.04)),
    Mark('pencil', Spot('a', 'hand'), Spot('it', 'nose', 0.1, 0.02)),
  ], host: Host.face, wild: true, shows: {'moustache', 'beard', 'ladder'}),
  Scene('shove', [
    Who('a', 'push', Spot('it', 'ground.r', 0.42), flip: true, hand: Spot('it', 'right.6'), hand2: Spot('it', 'right.7')),
    Mark('sweat', Spot('a', 'head', 0.24, -0.06)),
  ], host: Host.side),
  Scene('leaning', [Who('a', 'lean', Spot('it', 'ground.r', 0.26), hand: Spot('a', 'neck', 0.2, 0.2))], host: Host.side, quiet: true),
  Scene('tow-rope', [
    Who('a', 'pull', Spot('it', 'ground.r', 0.95), flip: true),
    Mark('rope', Spot('a', 'hand'), Spot('it', 'right.6')),
  ], host: Host.side),
  Scene('portrait', [
    Who('a', 'kneel', Spot('it', 'ground.r', 0.6), flip: true, hand: Spot('a', 'neck', -0.3, -0.06), hand2: Spot('a', 'neck', -0.24, -0.03)),
    Thing('cam', ['camera'], 0.25, Spot('a', 'neck', -0.33, -0.1), mine: 'mid', solid: true),
  ], host: Host.side, shows: {'photo', 'photos'}),
  Scene('careful-look', [Who('a', 'tiptoe', Spot('it', 'ground.r', 0.36), flip: true, face: Face.oh)], host: Host.side),
  Scene('under-it', [
    Who('a', 'squashed', Spot('it', 'ground', 0.06, 0.07), mine: 'back'),
    Mark('dizzy', Spot('a', 'head', -0.05, -0.24)),
  ], host: Host.below, wild: true, shows: {'heavy'}),
  Scene('hanging-on', [Who('a', 'hang', Spot('it', 'bottom.5', 0, 0.37), mine: 'neck', hand: Spot('it', 'bottom.5', 0.15, 0), hand2: Spot('it', 'bottom.5', -0.15, 0))], host: Host.below),
  Scene('porters', [
    Who('a', 'lift', Spot('it', 'bottom.3', 0, 0.02), mine: 'crown', hats: [Hat.none], hand: Spot('it', 'bottom.4'), hand2: Spot('it', 'bottom.15')),
    Who('b', 'lift', Spot('it', 'bottom.7', 0, 0.02), mine: 'crown', hats: [Hat.none], hand: Spot('it', 'bottom.85'), hand2: Spot('it', 'bottom.6')),
  ], host: Host.below, shows: {'heavy', 'strong'}),
  Scene('paper-ledge', [Who('a', 'sit', Spot('it', 'top.8', 0, 0.01), mine: 'seat'), Who('b', 'wave', Spot('it', 'top.5', 0, 0.0))], host: Host.paper),
  Scene('paper-fishing', [
    Who('a', 'fish', Spot('it', 'top.9', 0, 0.01), mine: 'seat', hats: [Hat.cap, Hat.bandana, Hat.beret]),
    Thing('catch', _caught, 0.24, Spot('it', 'right.3', 0.34, 0), mine: 'top.5'),
    Mark('rod', Spot('a', 'hand'), Spot('catch', 'top.5')),
  ], host: Host.paper, quiet: true, shows: {'fish', 'fishing', 'sea'}),
  Scene('paper-walk', [
    Who('a', 'walk', Spot('it', 'top.3', 0, 0)),
    Thing('pet', ['duck', 'chick', 'snail', 'cat', 'hedgehog'], 0.34, Spot('it', 'top.3', 0.56, 0)),
  ], host: Host.paper, quiet: true),
  Scene('paper-hang', [Who('a', 'hang', Spot('it', 'bottom.7', 0, 0.37), mine: 'neck', hand: Spot('it', 'bottom.7', 0.15, 0), hand2: Spot('it', 'bottom.7', -0.15, 0))], host: Host.paper),
];

/// Where a moustache goes: the place under the nose, and how wide, in shares
/// of the drawing's width and height. The one thing of a drawing that is
/// written down, once for each with a face that can take a joke.
const Map<String, (double, double, double)> noses = {
  'cat-box': (.49, .33, .2), 'dog-bath': (.48, .37, .22), 'sheep-knit': (.5, .44, .22), 'bear-honey': (.51, .38, .2), //
  'panda-bamboo': (.48, .42, .22), 'penguin-scarf': (.5, .26, .36), 'owl-book': (.52, .42, .3), 'snowman-melt': (.52, .41, .26),
  'ghost-tea': (.47, .37, .32), 'sun-shades': (.5, .53, .28), 'fluff-round': (.5, .46, .26), 'fluff-mitten': (.49, .51, .26),
  'tooth-smile': (.49, .40, .32), 'face-angry': (.5, .56, .3), 'face-surprise': (.5, .61, .34), 'bag-smile': (.41, .635, .34),
  'phone-mobile': (.6, .35, .32), 'rice-ball': (.49, .5, .26), 'lion-smile': (.555, .43, .3), 'star-puffy': (.48, .55, .26),
  'smiley': (.49, .5, .42),
  'tooth': (.52, .42, .36), 'brain': (.51, .46, .26), 'potato': (.46, .5, .3), 'cow-smile': (.535, .5, .3), 'tiger': (.51, .52, .32),
  'monkey': (.39, .29, .24), 'koala': (.51, .41, .3), 'cat': (.69, .36, .32), 'dog': (.37, .36, .28), 'lion': (.58, .49, .26),
  'octopus-happy': (.51, .28, .3), 'seal': (.38, .24, .22), 'sun-smile': (.505, .53, .28), 'sun-calm': (.505, .52, .28),
  'drop': (.5, .6, .34), 'stone': (.55, .53, .36), 'teddy': (.5, .345, .3), 'alien': (.455, .365, .3), 'snowman': (.45, .44, .24),
  'pumpkin-lantern': (.5, .69, .34), 'ghost': (.48, .37, .3), 'monster': (.55, .45, .3), 'robot': (.49, .28, .3),
  'face-laugh': (.5, .55, .38), 'face-oh': (.5, .59, .36), 'face-asleep': (.5, .66, .38), 'face-cross': (.5, .62, .36),
  'face-wink': (.54, .64, .34), 'king': (.49, .53, .42), 'doctor': (.53, .44, .3),
};

/// A rectangle with the outline of a drawing, or of a sheet of paper.
class Body {
  Body(this.rect, {this.art, this.shape, this.flip = false});

  final Rect rect;
  final ScribbleArt? art;
  final ArtShape? shape;
  final bool flip;

  double _x(double share) => rect.left + rect.width * share;
  double _own(double share) => flip ? 1 - share : share;

  Offset at(String name) {
    final s = shape, dot = name.indexOf('.');
    final edge = dot < 0 ? name : name.substring(0, dot);
    if (name == 'ground.r') return rect.bottomRight;
    final t = dot < 0 ? 0.5 : double.parse('0${name.substring(dot)}');
    double top(double x) => rect.top + rect.height * (s?.topAt(_own(x)) ?? 0);
    switch (edge) {
      case 'mid':
        return rect.center;
      case 'ground':
        return rect.bottomCenter;
      case 'top':
        return Offset(_x(t), top(t));
      case 'bottom':
        return Offset(_x(t), rect.top + rect.height * (s?.bottomAt(_own(t)) ?? 1));
      case 'left' || 'right':
        final left = (edge == 'left') != flip;
        final x = s == null ? (left ? 0.0 : 1.0) : (left ? s.leftAt(t) : s.rightAt(t));
        return Offset(_x(_own(x)), rect.top + rect.height * t);
      case 'seat':
        final x = _own(s?.seat ?? 0.5);
        return Offset(_x(x), top(x));
      case 'nose':
        final n = noses[art?.id] ?? (throw ArgumentError('${art?.id} has no nose'));
        return Offset(_x(_own(n.$1)), rect.top + rect.height * n.$2);
    }
    throw ArgumentError('a drawing has no $name');
  }

  /// Its outline, from above to below.
  List<Offset> get outline {
    final s = shape;
    if (s == null) return [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft, rect.topLeft];
    const n = ArtShape.cells;
    final over = <Offset>[], under = <Offset>[];
    for (var i = 0; i < n; i++) {
      final x = (i + 0.5) / n, a = s.topAt(x), b = s.bottomAt(x);
      if (a >= b) continue;
      over.add(Offset(_x(_own(x)), rect.top + rect.height * a));
      under.add(Offset(_x(_own(x)), rect.top + rect.height * b));
    }
    return over.isEmpty ? const [] : [...over, ...under.reversed, over.first];
  }
}

/// A scene with every place found, in figures.
class Staged {
  Staged(this.items, this.bounds, this.drawings);

  final List<InkItem> items;
  final Rect bounds;

  /// The drawings it brought along.
  final List<String> drawings;
}

class _Body {
  _Body(this.figure, this.origin, this.flip);

  final Figure figure;
  final Offset origin;
  final bool flip;

  Offset out(Offset p) => origin + Offset(flip ? -p.dx : p.dx, p.dy);
  Offset own(Offset p) => Offset(flip ? origin.dx - p.dx : p.dx - origin.dx, p.dy - origin.dy);
}

/// Works [scene] out. [host]: the drawing of the page it plays with, standing
/// on y 0. [may]: whether a drawing may be used. [mirror]: the other way
/// round; [host] is then given as the mirror shows it. Null when none fits.
Staged? stage(
  Scene scene,
  ScribbleLibrary library,
  Mulberry32 r, {
  Body? host,
  required bool Function(ScribbleArt) may,
  required Color ink,
  required Color other,
  bool mirror = false,
}) {
  final things = <String, Body>{'it': ?host}, people = <String, _Body>{}, bodies = <Who, _Body>{};
  final drawings = <String>[];

  Offset find(Spot s) {
    final d = Offset(s.dx, s.dy);
    if (s.of == null) return d;
    final b = people[s.of];
    return (b == null ? (things[s.of] ?? (throw StateError('${scene.id}: no ${s.of}'))).at(s.at) : b.out(b.figure.at(s.at))) + d;
  }

  // First where everything is, then whose hands go where.
  for (final p in scene.parts) {
    switch (p) {
      case Thing():
        final fits = [
          for (final id in p.want)
            if (library.byId[id] case final a? when may(a) && !drawings.contains(a.id) && (!mirror || a.mirror)) a,
        ];
        if (fits.isEmpty) return null;
        final a = r.pick(fits), k = p.big / math.max(a.width, a.height);
        final size = Size(a.width * k, a.height * k), shape = shapeOf(a, library);
        final at0 = Body(Offset.zero & size, art: a, shape: shape, flip: p.flip).at(p.mine);
        things[p.name] = Body((find(p.on) - at0) & size, art: a, shape: shape, flip: p.flip);
        drawings.add(a.id);
      case Who():
        final f = Figure(Pose.all[p.pose]!), mine = f.at(p.mine);
        final b = _Body(f, find(p.on) - Offset(p.flip ? -mine.dx : mine.dx, mine.dy), p.flip);
        people[p.name] = bodies[p] = b;
      case Mark():
        break;
    }
  }
  for (final p in scene.parts.whereType<Who>()) {
    if (p.hand == null && p.hand2 == null) continue;
    final b = bodies[p]!;
    final f = Figure(
      Pose.all[p.pose]!,
      hand: p.hand == null ? null : b.own(find(p.hand!)),
      hand2: p.hand2 == null ? null : b.own(find(p.hand2!)),
    );
    people[p.name] = bodies[p] = _Body(f, b.origin, b.flip);
  }

  final items = <InkItem>[];
  for (final p in scene.parts) {
    switch (p) {
      case Thing():
        final b = things[p.name]!, a = b.art!, turn = p.turn * math.pi / 180;
        if (p.solid) items.add(PenLine(b.outline, cover: true, width: 0, soft: false));
        final held = find(p.on), d = b.rect.center - held;
        final c = math.cos(turn), s = math.sin(turn);
        items.add(
          PenStamp(a.id, Turned(held + Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c), b.rect.size, turn), ink: other, flipX: p.flip, over: p.solid),
        );
      case Who():
        final b = bodies[p]!;
        final hats = p.hats.isEmpty ? const [Hat.none, Hat.none, Hat.tuft, Hat.tuft, Hat.curls, Hat.long, Hat.pigtails, Hat.bun, Hat.cap, Hat.bow] : p.hats;
        for (final l in drawFigure(b.figure, r: r, face: p.face ?? Pose.all[p.pose]!.face, hat: r.pick(hats))) {
          items.add(l.to(b.out));
        }
      case Mark():
        final to = p.to, n = p.kind == 'moustache' ? noses[host?.art?.id] : null;
        items.addAll(_mark(p.kind, find(p.on), to == null ? null : find(to), r, ink, n == null ? 0.2 : n.$3 * host!.rect.width));
    }
  }

  if (mirror) {
    for (final (i, x) in items.indexed) {
      items[i] = switch (x) {
        PenLine() => x.to((p) => Offset(-p.dx, p.dy)),
        PenStamp(:final place) => PenStamp(
          x.id,
          Turned(Offset(-place.center.dx, place.center.dy), place.size, -place.angle),
          ink: x.ink,
          flipX: !x.flipX,
          over: x.over,
        ),
      };
    }
  }
  Rect? bounds;
  void include(Rect q) => bounds = bounds?.expandToInclude(q) ?? q;
  for (final i in items) {
    switch (i) {
      case PenLine(:final points):
        for (final p in points) {
          include(Rect.fromCircle(center: p, radius: 0.012));
        }
      case PenStamp(:final place):
        include(place.bounds);
    }
  }
  return Staged(items, bounds!, drawings);
}

/// [items] with [k] units for each figure, moved by [by].
List<InkItem> scaled(List<InkItem> items, double k, [Offset by = Offset.zero]) => [
  for (final i in items)
    switch (i) {
      PenLine() => i.to((p) => p * k + by),
      PenStamp() => PenStamp(i.id, Turned(i.place.center * k + by, i.place.size * k, i.place.angle), ink: i.ink, flipX: i.flipX, over: i.over),
    },
];

/// The lines of a [Mark].
List<PenLine> _mark(String kind, Offset a, Offset? to, Mulberry32 r, Color ink, double wide) {
  double j(double v) => r.between(-v, v);
  final b = to ?? a, d = b - a, far = math.max(d.distance, 1e-6), u = d / far, n = Offset(-u.dy, u.dx);
  List<Offset> ring(Offset c, double rx, [double? ry]) => [
    for (var i = 0; i <= 10; i++) c + Offset(math.cos(i * math.pi / 5) * rx, math.sin(i * math.pi / 5) * (ry ?? rx)),
  ];
  switch (kind) {
    case 'rope':
      return [
        PenLine([a, Offset.lerp(a, b, 0.3)! + Offset(0, far * 0.07), Offset.lerp(a, b, 0.7)! + Offset(0, far * 0.07), b], ink: ink),
      ];
    case 'string':
      return [
        PenLine([a, Offset.lerp(a, b, 0.33)! + n * far * 0.09, Offset.lerp(a, b, 0.66)! - n * far * 0.07, b], width: 0.75, ink: ink),
      ];
    case 'dashes':
      return [
        for (final t in const [0.0, 0.36, 0.72]) PenLine([Offset.lerp(a, b, t)! + n * j(0.01), Offset.lerp(a, b, t + 0.2)! + n * j(0.01)], width: 0.85, ink: ink),
      ];
    case 'rod':
      // Up and ahead of the hand, and the line straight down from its tip.
      final tip = Offset(b.dx, math.min(a.dy, b.dy) - 0.3);
      return [
        PenLine([a + (a - tip) * 0.2, Offset.lerp(a, tip, 0.55)! + const Offset(-0.03, -0.07), tip], width: 1.1, ink: ink),
        PenLine([tip, Offset.lerp(tip, b, 0.5)! + Offset(0.02, 0), b], width: 0.7, ink: ink),
      ];
    case 'pencil':
      // As long as it likes: from behind the hand to the point.
      const h = 0.026;
      final tail = a - u * 0.14, neck = b - u * 0.07;
      return [
        PenLine([tail + n * h, neck + n * h, b, neck - n * h, tail - n * h, tail + n * h], cover: true, soft: false, width: 0.9, ink: ink),
        PenLine([neck + n * h, neck - n * h], width: 0.8, ink: ink),
        PenLine([tail + n * h + u * 0.035, tail - n * h + u * 0.035], width: 0.8, ink: ink),
      ];
    case 'ladder':
      const w = 0.085;
      final rungs = (far / 0.13).floor();
      return [
        for (final s in const [-1.0, 1.0]) PenLine([a + n * w * s + n * j(0.006), b + n * w * s], ink: ink),
        for (var i = 1; i < rungs; i++) PenLine([a + u * (i * far / rungs) + n * w, a + u * (i * far / rungs) - n * w], width: 0.9, ink: ink),
      ];
    case 'flag':
      return [
        PenLine([a, b], width: 1.1, ink: ink),
        PenLine([b, b + const Offset(0.14, 0.01), b + const Offset(0.2, 0.06), b + const Offset(0.34, 0.05), b + const Offset(0.31, 0.2), b + const Offset(0.18, 0.2), b + const Offset(0.1, 0.16), Offset.lerp(b, a, 0.3)!], cover: true, ink: ink),
      ];
    case 'moustache':
      return moustacheOn(a, wide);
    case 'crown':
      return [
        PenLine([for (final (x, y) in const [(-0.11, 0.02), (-0.14, -0.14), (-0.06, -0.06), (0.0, -0.17), (0.06, -0.06), (0.14, -0.14), (0.11, 0.02), (-0.11, 0.02)]) a + Offset(x, y)], soft: false, cover: true, ink: ink),
      ];
    case 'dizzy':
      return [
        PenLine([for (var i = 1; i <= 15; i++) a + Offset(math.cos(i * 0.42) * 0.15, math.sin(i * 0.42) * 0.045)], width: 0.8, ink: ink),
        for (final x in const [-0.15, 0.02, 0.17])
          for (final t in const [0.0, 1.05, 2.1])
            PenLine([a + Offset(x, -0.06 * (1 - x.abs() * 4)) + Offset(math.cos(t), math.sin(t)) * 0.032, a + Offset(x, -0.06 * (1 - x.abs() * 4)) - Offset(math.cos(t), math.sin(t)) * 0.032], width: 0.75, ink: ink),
      ];
    case 'sweat':
      return [
        for (final (x, y) in const [(0.0, 0.0), (0.06, -0.12)])
          PenLine([a + Offset(x, y - 0.05), a + Offset(x + 0.028, y + 0.01), a + Offset(x, y + 0.035), a + Offset(x - 0.028, y + 0.01), a + Offset(x, y - 0.05)], width: 0.8, ink: ink),
      ];
    case 'puff':
      return [
        for (final (x, y, s) in const [(0.0, -0.03, 0.05), (-0.1, -0.06, 0.035), (-0.17, -0.02, 0.022)])
          PenLine([for (var i = 0; i <= 7; i++) a + Offset(x, y) + Offset(math.cos(i * 0.75 + 1), math.sin(i * 0.75 + 1)) * s], width: 0.8, ink: ink),
      ];
    case 'dream':
      return [
        for (final (x, y, s) in const [(0.0, 0.0, 0.022), (0.05, -0.08, 0.036), (0.13, -0.19, 0.06)]) PenLine(ring(a + Offset(x, y), s, s * 0.85), width: 0.8, ink: ink),
      ];
    case 'drops':
      return [
        for (final (x, y) in const [(0.0, 0.0), (0.06, 0.07), (-0.03, 0.11), (0.05, -0.07)]) PenLine([a + Offset(x, y), a + Offset(x + 0.012, y + 0.045)], width: 0.9, ink: ink),
      ];
    case 'rain':
      return [
        for (var i = 0; i < 9; i++)
          if (Offset(-0.68 + i * 0.17, (i % 3) * 0.1 - 0.1) case final q) PenLine([a + q, a + q + const Offset(-0.025, 0.09)], width: 0.85, ink: ink),
      ];
    case 'bang':
      return [
        for (var i = 0; i < 7; i++)
          if (Offset(math.cos(i * math.pi / 3.5 + 0.3), math.sin(i * math.pi / 3.5 + 0.3)) case final q) PenLine([a + q * 0.06, a + q * (i.isEven ? 0.15 : 0.11)], width: 0.9, ink: ink),
      ];
    case 'love':
      return [
        for (final (x, y, s) in const [(0.0, 0.0, 0.075), (0.15, -0.13, 0.05)])
          PenLine([
            for (var i = 0; i <= 16; i++)
              if (i * math.pi / 8 case final t)
                a + Offset(x + s * math.pow(math.sin(t), 3).toDouble(), y - s * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16),
          ], width: 0.9, ink: ink),
      ];
    case 'floor':
      return [
        for (final (x, y, w) in const [(-0.3, 0.0, 0.34), (0.25, 0.05, 0.4)])
          PenLine([for (var i = 0; i <= 6; i++) a + Offset(x + (i / 6 - 0.5) * w * 2, y + (i.isOdd ? 0.03 : -0.01))], width: 0.9, ink: ink),
      ];
  }
  throw ArgumentError('no mark $kind');
}
