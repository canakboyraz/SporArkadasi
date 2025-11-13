import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://xvmdizdlodfxeolchzvn.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inh2bWRpemRsb2RmeGVvbGNoenZuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMwMzUyNjUsImV4cCI6MjA3ODYxMTI2NX0.wjL2SJvKjgnAikKt2l4IYlAwMQjM0XhYWL1QEmQQmts';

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
