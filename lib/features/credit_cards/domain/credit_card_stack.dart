/// Where a card sits in the deck while the user swipes.
enum CardStackRole {
  /// The face that opens the detail screen.
  front,

  /// A card peeking behind the front face.
  behind,

  /// The front face flying off as the next card comes forward.
  leaving,
}

/// Layout for one card in the deck.
///
/// [depth] 0 is the front face; 1 and 2 peek behind it. [fly] is a horizontal
/// offset in card-widths (negative moves toward the leading edge).
class CardStackPose {
  const CardStackPose({
    required this.depth,
    required this.fly,
    required this.opacity,
    required this.role,
  });

  final double depth;
  final double fly;
  final double opacity;
  final CardStackRole role;
}

/// Cards drawn behind the front face. At most two, so the deck shows
/// two or three faces.
int creditCardStackBehindCount(int length) {
  if (length <= 1) return 0;
  if (length == 2) return 1;
  return 2;
}

/// Index [steps] away from [index], wrapping inside [length].
int creditCardStackIndex(int index, int steps, int length) {
  if (length <= 0) return 0;
  final mod = (index + steps) % length;
  return mod < 0 ? mod + length : mod;
}

/// Poses for the cards that should be painted.
///
/// [shift] runs from -1 to 1. Negative brings the next card forward; positive
/// brings the previous card back. Zero is the resting deck.
Map<int, CardStackPose> creditCardStackPoses({
  required int front,
  required double shift,
  required int length,
}) {
  if (length <= 0) return const {};
  final s = shift.clamp(-1.0, 1.0);
  final origin = creditCardStackIndex(front, 0, length);
  int at(int delta) => creditCardStackIndex(origin, delta, length);

  final poses = <int, CardStackPose>{};

  void add(int index, CardStackPose pose) {
    if (pose.opacity <= 0.01) return;
    if (pose.fly == 0 && pose.depth > 2.2) return;
    poses[index] = pose;
  }

  if (length == 1) {
    add(
      origin,
      const CardStackPose(
        depth: 0,
        fly: 0,
        opacity: 1,
        role: CardStackRole.front,
      ),
    );
    return poses;
  }

  if (s < 0) {
    final p = -s;
    add(
      at(0),
      CardStackPose(
        depth: 0,
        fly: s,
        opacity: 1 - p,
        role: CardStackRole.leaving,
      ),
    );
    add(
      at(1),
      CardStackPose(
        depth: 1 - p,
        fly: 0,
        opacity: 1,
        role: p >= 0.5 ? CardStackRole.front : CardStackRole.behind,
      ),
    );
    if (length > 2) {
      add(
        at(2),
        CardStackPose(
          depth: 2 - p,
          fly: 0,
          opacity: 1,
          role: CardStackRole.behind,
        ),
      );
    }
    if (length > 3) {
      final depth = 3 - p;
      if (depth <= 2.2) {
        add(
          at(3),
          CardStackPose(
            depth: depth,
            fly: 0,
            opacity: ((2.2 - depth) / 0.2).clamp(0.0, 1.0),
            role: CardStackRole.behind,
          ),
        );
      }
    }
    return poses;
  }

  final p = s;
  final prev = at(-1);
  add(
    origin,
    CardStackPose(
      depth: p,
      fly: 0,
      opacity: 1,
      role: p < 0.5 ? CardStackRole.front : CardStackRole.behind,
    ),
  );
  if (p > 0) {
    add(
      prev,
      CardStackPose(
        depth: 0,
        fly: p - 1,
        opacity: 1,
        role: CardStackRole.front,
      ),
    );
  }
  if (length >= 2) {
    final next = at(1);
    if (p == 0 || next != prev) {
      final depth = 1 + p;
      add(
        next,
        CardStackPose(
          depth: depth > 2 ? 2 : depth,
          fly: 0,
          opacity: 1,
          role: CardStackRole.behind,
        ),
      );
    }
  }
  if (length >= 3) {
    final third = at(2);
    if (p == 0 || third != prev) {
      final depth = 2 + p;
      add(
        third,
        CardStackPose(
          depth: depth > 2 ? 2 : depth,
          fly: 0,
          opacity: depth > 2 ? (1 - p).clamp(0.0, 1.0) : 1,
          role: CardStackRole.behind,
        ),
      );
    }
  }
  return poses;
}
