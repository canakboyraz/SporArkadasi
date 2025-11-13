-- ============================================
-- Spor Arkadaşı - Supabase Veritabanı Şeması
-- ============================================
-- Bu SQL dosyasını Supabase Dashboard > SQL Editor'de çalıştırın
--
-- Adımlar:
-- 1. https://app.supabase.com/project/xvmdizdlodfxeolchzvn/sql/new
-- 2. Bu dosyanın içeriğini kopyalayıp yapıştırın
-- 3. "RUN" butonuna tıklayın
-- ============================================

-- ============================================
-- 1. USERS TABLOSU
-- ============================================
-- Kullanıcı profil bilgilerini saklar
-- Supabase Auth ile entegre çalışır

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

-- Users için güvenlik politikaları
CREATE POLICY "Herkes profilleri görebilir"
    ON users FOR SELECT
    USING (true);

CREATE POLICY "Kullanıcılar kendi profillerini güncelleyebilir"
    ON users FOR UPDATE
    USING (auth.uid() = id);

-- ============================================
-- 2. ACTIVITIES TABLOSU
-- ============================================
-- Spor aktivitelerini saklar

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

-- Aktiviteler için güvenlik politikaları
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

-- ============================================
-- 3. PARTICIPANTS TABLOSU
-- ============================================
-- Aktivitelere katılımları yönetir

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

-- Katılımcılar için güvenlik politikaları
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

-- ============================================
-- 4. MESSAGES TABLOSU
-- ============================================
-- Chat mesajlarını saklar (Realtime ile çalışır)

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

-- Mesajlar için güvenlik politikaları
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

-- ============================================
-- 5. TRIGGER'LAR VE FONKSİYONLAR
-- ============================================

-- Yeni kullanıcı kaydı olduğunda otomatik profil oluştur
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

-- Trigger: Auth kullanıcısı oluşturulduğunda çalışır
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Updated_at alanını otomatik güncelle
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Updated_at trigger'ları
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_activities_updated_at
    BEFORE UPDATE ON activities
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 6. İNDEKSLER (Performans İyileştirme)
-- ============================================

-- Aktiviteler için indeksler
CREATE INDEX idx_activities_creator_id ON activities(creator_id);
CREATE INDEX idx_activities_date_time ON activities(date_time);
CREATE INDEX idx_activities_sport_type ON activities(sport_type);
CREATE INDEX idx_activities_status ON activities(status);
CREATE INDEX idx_activities_location ON activities(latitude, longitude);

-- Katılımcılar için indeksler
CREATE INDEX idx_participants_activity_id ON participants(activity_id);
CREATE INDEX idx_participants_user_id ON participants(user_id);
CREATE INDEX idx_participants_status ON participants(status);

-- Mesajlar için indeksler
CREATE INDEX idx_messages_activity_id ON messages(activity_id);
CREATE INDEX idx_messages_sender_id ON messages(sender_id);
CREATE INDEX idx_messages_created_at ON messages(created_at);

-- ============================================
-- KURULUM TAMAMLANDI! ✅
-- ============================================
--
-- Sonraki Adımlar:
-- 1. Database > Replication bölümüne gidin
-- 2. "messages" tablosunu Realtime için aktif edin
-- 3. Flutter uygulamanızı çalıştırın: flutter run
--
-- ============================================
