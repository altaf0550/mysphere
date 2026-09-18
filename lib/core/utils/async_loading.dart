import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True only while waiting for the first Firebase snapshot.
///
/// Reloads (auth token, stream restart) keep [AsyncValue.hasValue], so using
/// raw `isLoading` would flash a skeleton over data the user already has.
bool isInitialAsyncLoading(AsyncValue<dynamic> value) =>
    value.isLoading && !value.hasValue;
