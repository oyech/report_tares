class ImageKitConfig {
  static const url = String.fromEnvironment(
    'IMAGEKIT_URL',
    defaultValue: 'https://ik.imagekit.io/eo32fcphw',
  );

  static const publicKey = String.fromEnvironment(
    'IMAGEKIT_PUBLIC_KEY',
    defaultValue: 'public_2QsxJg3/4Ow2VgcMqKVeiA5b2ek=',
  );

  static const privateKey = String.fromEnvironment(
    'IMAGEKIT_PRIVATE_KEY',
    defaultValue: 'private_rR6tPboo614uAK6k9Zk+eXcyg2w=',
  );

  static bool get isConfigured => url.isNotEmpty && publicKey.isNotEmpty;
  static bool get hasPrivateKey => privateKey.isNotEmpty;
}
