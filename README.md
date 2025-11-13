# Spor Arkadaşı - Sports Buddy Finder App

Modern ve kullanıcı dostu bir spor arkadaşı bulma uygulaması. Flutter ve Supabase ile geliştirilmiştir.

## Özellikler

- 🏃 Spor aktiviteleri oluşturma ve yönetme
- 🔍 Konum bazlı aktivite arama ve filtreleme
- 💬 Gerçek zamanlı grup sohbeti (Supabase Realtime)
- 👥 Katılımcı onay sistemi
- 📱 Modern ve kullanıcı dostu arayüz
- 🎨 Gradient'li güzel UI tasarımı
- 🔐 Güvenli kimlik doğrulama (Supabase Auth)

## Teknoloji Stack

- **Flutter** - UI Framework
- **Supabase** - Backend (Auth, Database, Realtime)
- **Riverpod** - State Management
- **Google Fonts** - Tipografi
- **Google Maps** - Konum servisleri

## Kurulum

### 1. Ön Gereksinimler

- Flutter SDK (3.0.0 veya üzeri)
- Dart SDK
- Android Studio / Xcode (mobil geliştirme için)
- Supabase hesabı

### 2. Flutter Kurulumu

Flutter'ı kurmak için: https://flutter.dev/docs/get-started/install

```bash
# Flutter kurulumunu kontrol et
flutter doctor
```

### 3. Projeyi Klonlama

```bash
git clone <repository-url>
cd SporArkadasi
```

### 4. Bağımlılıkları Yükleme

```bash
flutter pub get
```

### 5. Supabase Kurulumu

#### 5.1. Supabase Projesi Oluşturma

1. https://app.supabase.com adresine gidin
2. "New Project" tıklayarak yeni proje oluşturun
3. Proje adı, veritabanı şifresi belirleyin ve bölge seçin

#### 5.2. Veritabanı Şemasını Oluşturma

Supabase Dashboard'da SQL Editor'e gidin ve aşağıdaki SQL komutlarını çalıştırın:

```sql
-- Users tablosu (Supabase Auth ile entegre)
CREATE TABLE users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    avatar_url TEXT,
    bio TEXT,
    phone_number TEXT,
    birth_date DATE,
    gender TEXT,
    favorite_sports TEXT[],
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Row Level Security (RLS) aktif et
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Users için politikalar
CREATE POLICY "Herkes profilleri görebilir"
    ON users FOR SELECT
    USING (true);

CREATE POLICY "Kullanıcılar kendi profillerini güncelleyebilir"
    ON users FOR UPDATE
    USING (auth.uid() = id);

-- Activities tablosu
CREATE TABLE activities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    creator_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    sport_type TEXT NOT NULL,
    skill_level TEXT NOT NULL,
    gender_preference TEXT NOT NULL,
    date_time TIMESTAMP WITH TIME ZONE NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    location_name TEXT NOT NULL,
    max_participants INTEGER NOT NULL CHECK (max_participants >= 2),
    current_participants INTEGER NOT NULL DEFAULT 1,
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'full', 'completed', 'cancelled')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Activities için RLS
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Herkes aktiviteleri görebilir"
    ON activities FOR SELECT
    USING (true);

CREATE POLICY "Kimlik doğrulaması yapılmış kullanıcılar aktivite oluşturabilir"
    ON activities FOR INSERT
    WITH CHECK (auth.uid() = creator_id);

CREATE POLICY "Oluşturanlar aktivitelerini güncelleyebilir"
    ON activities FOR UPDATE
    USING (auth.uid() = creator_id);

CREATE POLICY "Oluşturanlar aktivitelerini silebilir"
    ON activities FOR DELETE
    USING (auth.uid() = creator_id);

-- Participants tablosu
CREATE TABLE participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    activity_id UUID NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(activity_id, user_id)
);

-- Participants için RLS
ALTER TABLE participants ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Herkes katılımcıları görebilir"
    ON participants FOR SELECT
    USING (true);

CREATE POLICY "Kullanıcılar katılım isteği gönderebilir"
    ON participants FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Aktivite oluşturanlar katılımcı durumunu güncelleyebilir"
    ON participants FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM activities
            WHERE activities.id = participants.activity_id
            AND activities.creator_id = auth.uid()
        )
    );

CREATE POLICY "Kullanıcılar kendi katılımlarını silebilir"
    ON participants FOR DELETE
    USING (auth.uid() = user_id);

-- Messages tablosu
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    activity_id UUID NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    type TEXT NOT NULL DEFAULT 'text' CHECK (type IN ('text', 'image', 'system')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Messages için RLS
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Katılımcılar mesajları görebilir"
    ON messages FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM participants
            WHERE participants.activity_id = messages.activity_id
            AND participants.user_id = auth.uid()
            AND participants.status = 'approved'
        )
        OR
        EXISTS (
            SELECT 1 FROM activities
            WHERE activities.id = messages.activity_id
            AND activities.creator_id = auth.uid()
        )
    );

CREATE POLICY "Katılımcılar mesaj gönderebilir"
    ON messages FOR INSERT
    WITH CHECK (
        (
            EXISTS (
                SELECT 1 FROM participants
                WHERE participants.activity_id = messages.activity_id
                AND participants.user_id = auth.uid()
                AND participants.status = 'approved'
            )
            OR
            EXISTS (
                SELECT 1 FROM activities
                WHERE activities.id = messages.activity_id
                AND activities.creator_id = auth.uid()
            )
        )
        AND auth.uid() = sender_id
    );

-- Kullanıcı kayıt olduğunda otomatik profil oluştur
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (id, email, full_name, created_at, updated_at)
    VALUES (
        new.id,
        new.email,
        COALESCE(new.raw_user_meta_data->>'full_name', 'Yeni Kullanıcı'),
        NOW(),
        NOW()
    );
    RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger oluştur
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Updated_at otomatik güncelleme fonksiyonu
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Updated_at trigger'ları
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_activities_updated_at BEFORE UPDATE ON activities
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

#### 5.3. Realtime Ayarları

1. Supabase Dashboard'da **Database > Replication** bölümüne gidin
2. `messages` tablosunu Realtime için aktif edin

#### 5.4. API Bilgilerini Yapılandırma

1. Supabase Dashboard'da **Settings > API** bölümüne gidin
2. **Project URL** ve **anon public** key'i kopyalayın
3. `lib/core/config/supabase_config.dart` dosyasını açın
4. Kopyaladığınız bilgileri yapıştırın:

```dart
static const String supabaseUrl = 'YOUR_SUPABASE_URL';
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

### 6. Uygulamayı Çalıştırma

```bash
# Bağlı cihazları listele
flutter devices

# Uygulamayı çalıştır
flutter run
```

## Proje Yapısı

```
lib/
├── core/
│   ├── config/         # Supabase yapılandırması
│   ├── constants/      # Uygulama sabitleri
│   ├── theme/          # Tema ve stil tanımlamaları
│   └── utils/          # Yardımcı fonksiyonlar
├── features/
│   ├── auth/           # Kimlik doğrulama
│   │   ├── models/
│   │   ├── providers/
│   │   └── screens/
│   ├── activities/     # Aktivite yönetimi
│   │   ├── models/
│   │   ├── providers/
│   │   ├── screens/
│   │   └── widgets/
│   ├── chat/           # Sohbet sistemi
│   │   ├── models/
│   │   ├── providers/
│   │   └── screens/
│   └── profile/        # Kullanıcı profili
│       └── screens/
├── shared/             # Paylaşılan widgetlar ve servisler
└── main.dart           # Uygulama giriş noktası
```

## Ekranlar

### 1. Kimlik Doğrulama
- **Login Screen**: Kullanıcı girişi
- **Register Screen**: Yeni kullanıcı kaydı

### 2. Ana Ekranlar
- **Home Screen**: Aktiviteleri listeleme ve filtreleme
- **Create Activity Screen**: Yeni aktivite oluşturma
- **Activity Detail Screen**: Aktivite detayları ve katılım
- **Chat Screen**: Grup sohbeti
- **Profile Screen**: Kullanıcı profili

## Özellik Geliştirme Önerileri

- [ ] Profil düzenleme ekranı
- [ ] Konum seçimi için harita entegrasyonu
- [ ] Push notifications
- [ ] Kullanıcı arama ve arkadaş ekleme
- [ ] Aktivite derecelendirme sistemi
- [ ] Fotoğraf paylaşımı
- [ ] Sosyal medya entegrasyonu
- [ ] Dark mode desteği

## Lisans

Bu proje MIT lisansı altında lisanslanmıştır.

## Katkıda Bulunma

Pull request'ler kabul edilir. Büyük değişiklikler için lütfen önce bir issue açarak neyi değiştirmek istediğinizi tartışın.

## İletişim

Sorularınız için issue açabilirsiniz.
