import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/features/credit_cards/domain/credit_card_stack.dart';

void main() {
  test('stack index wraps forward and backward', () {
    expect(creditCardStackIndex(2, 1, 3), 0);
    expect(creditCardStackIndex(0, -1, 3), 2);
    expect(creditCardStackIndex(0, -4, 3), 2);
    expect(creditCardStackIndex(1, 2, 5), 3);
    expect(creditCardStackIndex(4, 0, 5), 4);
    expect(creditCardStackIndex(0, 1, 0), 0);
    expect(creditCardStackIndex(3, 1, 1), 0);
  });

  test('behind count keeps two or three faces visible', () {
    expect(creditCardStackBehindCount(0), 0);
    expect(creditCardStackBehindCount(1), 0);
    expect(creditCardStackBehindCount(2), 1);
    expect(creditCardStackBehindCount(6), 2);
  });

  test('resting deck peeks the next two cards and no further', () {
    final poses = creditCardStackPoses(front: 0, shift: 0, length: 4);

    expect(poses.keys.toSet(), {0, 1, 2});
    expect(poses[0]!.role, CardStackRole.front);
    expect(poses[0]!.depth, 0);
    expect(poses[1]!.depth, 1);
    expect(poses[1]!.role, CardStackRole.behind);
    expect(poses[2]!.depth, 2);
    expect(poses.containsKey(3), isFalse);
  });

  test('a full swipe forward lands the next card in front', () {
    final poses = creditCardStackPoses(front: 2, shift: -1, length: 3);

    expect(poses.containsKey(2), isFalse);
    expect(poses[0]!.role, CardStackRole.front);
    expect(poses[0]!.depth, 0);
    expect(poses[1]!.role, CardStackRole.behind);
    expect(poses[1]!.depth, closeTo(1, 0.001));
  });

  test('previous card is drawn once when it is already peeking', () {
    final poses = creditCardStackPoses(front: 0, shift: 0.5, length: 3);

    expect(poses.length, 3);
    expect(poses[2]!.role, CardStackRole.front);
    expect(poses[2]!.fly, closeTo(-0.5, 0.001));
    expect(poses[2]!.depth, 0);
    expect(poses[0]!.depth, closeTo(0.5, 0.001));
    expect(poses[1]!.role, CardStackRole.behind);
  });

  test('two-card deck keeps a single copy of the other card', () {
    final resting = creditCardStackPoses(front: 0, shift: 0, length: 2);
    expect(resting.keys.toSet(), {0, 1});
    expect(resting[1]!.depth, 1);

    final previous = creditCardStackPoses(front: 0, shift: 0.4, length: 2);
    expect(previous.length, 2);
    expect(previous[1]!.fly, closeTo(-0.6, 0.001));
    expect(previous[1]!.role, CardStackRole.front);
  });
}
