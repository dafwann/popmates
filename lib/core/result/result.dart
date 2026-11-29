/// Lightweight Result type to avoid try-catch bubbling into the UI layer.
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.message, {this.cause});
  final String message;
  final Object? cause;
}

extension ResultX<T> on Result<T> {
  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  T get value => (this as Ok<T>).value;
  String get message => (this as Err<T>).message;

  R fold<R>(R Function(T) onOk, R Function(String) onErr) =>
      switch (this) {
        Ok<T> ok => onOk(ok.value),
        Err<T> err => onErr(err.message),
      };
}
