import 'package:flutter_riverpod/flutter_riverpod.dart';

extension AsyncValueDataOr<T> on AsyncValue<T> {
  T dataOr(T fallback) {
    return switch (this) {
      AsyncData(:final value) => value,
      _ => fallback,
    };
  }
}
