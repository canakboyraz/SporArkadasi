import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // TODO: Supabase projenizden alacağınız bilgileri buraya ekleyin
  // https://app.supabase.com adresinden projenizi oluşturup
  // Settings > API bölümünden URL ve anon key bilgilerini alabilirsiniz

  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
