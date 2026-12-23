sealed class Async<T> {
  const Async();
}

class AsyncIdle<T> extends Async<T> {
  const AsyncIdle();
}

class AsyncLoading<T> extends Async<T> {
  const AsyncLoading();
}

class AsyncData<T> extends Async<T> {
  final T value;
  const AsyncData(this.value);
}

class AsyncFailure<T> extends Async<T> {
  final String message;
  const AsyncFailure(this.message);
}

extension AsyncRefresh<T> on Async<T> {
  /// What to show while loading: a refresh keeps the data already on screen.
  Async<T> loading({required bool refresh}) =>
      refresh && this is AsyncData<T> ? this : AsyncLoading<T>();

  /// What to show after a failure: data kept by [loading] stays.
  Async<T> failed(String message) =>
      this is AsyncData<T> ? this : AsyncFailure<T>(message);
}
