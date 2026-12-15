/// A value plus whether it came from the on-device cache because the network was unavailable.
class Cached<T> {
  const Cached(this.value, {required this.fromCache});

  final T value;
  final bool fromCache;
}
