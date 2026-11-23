class JovxConfig {
  static const appVersion = '0.17.88';
  static const buildNumber = 1781;

  static const supabaseUrl = 'https://mxtyrcxofcswcrfcjvaf.supabase.co';

  // Public/publishable browser key from the existing JOVX client.
  // This is not a service-role secret.
  static const supabaseAnonKey =
      'sb_publishable_29dmaSipkNXSxXHAss4UTg_BOGT2Vrf';

  static const membershipPriceSyp = 190000;
  static const qrLifetimeSeconds = 45;

  // Visual release label only. This does not lift the backend Production Hold.
  static const dukkanExperimental = bool.fromEnvironment(
    'JOVX_DUKKAN_EXPERIMENTAL',
    defaultValue: true,
  );
}

