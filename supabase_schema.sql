-- FINDAM Database Schema for Supabase
-- Execute these SQL commands in your Supabase SQL Editor

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Create custom types
CREATE TYPE item_status AS ENUM ('lost', 'found', 'claimed', 'returned');
CREATE TYPE claim_status AS ENUM ('pending', 'approved', 'rejected', 'disputed');
CREATE TYPE reward_status AS ENUM ('pending', 'released', 'cancelled');
CREATE TYPE transaction_status AS ENUM ('pending', 'held', 'released', 'cancelled', 'disputed', 'failed');
CREATE TYPE transaction_type AS ENUM ('reward_payment', 'payout', 'refund');
CREATE TYPE user_role AS ENUM ('user', 'admin', 'moderator');

-- Items table
CREATE TABLE items (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    status item_status DEFAULT 'lost',
    location TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    date_found TIMESTAMP WITH TIME ZONE,
    date_lost TIMESTAMP WITH TIME ZONE,
    reward_amount DECIMAL(10,2),
    contact_info TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Item images table
CREATE TABLE item_images (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    image_url TEXT NOT NULL,
    is_primary BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Claims table
CREATE TABLE claims (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    claimant_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    description TEXT NOT NULL,
    proof_of_ownership TEXT,
    status claim_status DEFAULT 'pending',
    admin_notes TEXT,
    reviewed_by UUID REFERENCES auth.users(id),
    reviewed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Chat messages table
CREATE TABLE chat_messages (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    receiver_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    message TEXT NOT NULL,
    message_type TEXT DEFAULT 'text' NOT NULL,
    attachment_url TEXT,
    mime_type TEXT,
    is_encrypted BOOLEAN DEFAULT FALSE,
    encryption_iv TEXT,
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Rewards table
CREATE TABLE rewards (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    amount DECIMAL(10,2) NOT NULL,
    status reward_status DEFAULT 'pending',
    payment_method TEXT,
    transaction_id TEXT,
    released_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE transactions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    reward_id UUID REFERENCES rewards(id) ON DELETE CASCADE,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    payer_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    receiver_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    amount DECIMAL(10,2) NOT NULL,
    commission DECIMAL(10,2) DEFAULT 0,
    type transaction_type DEFAULT 'reward_payment',
    status transaction_status DEFAULT 'pending',
    fapshi_reference TEXT,
    payout_reference TEXT,
    held_at TIMESTAMP WITH TIME ZONE,
    released_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- User profiles table (extends auth.users)
CREATE TABLE user_profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    display_name TEXT,
    bio TEXT,
    phone TEXT,
    avatar_url TEXT,
    location TEXT,
    availability_status TEXT DEFAULT 'available',
    skills TEXT[] DEFAULT '{}',
    notification_push BOOLEAN DEFAULT TRUE,
    notification_email BOOLEAN DEFAULT TRUE,
    notification_sms BOOLEAN DEFAULT FALSE,
    is_verified BOOLEAN DEFAULT FALSE,
    trust_score INTEGER DEFAULT 100,
    total_items_found INTEGER DEFAULT 0,
    total_items_lost INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT FALSE,
    last_active_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Categories table
CREATE TABLE categories (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    icon TEXT,
    color TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Notifications table
CREATE TABLE notifications (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT NOT NULL, -- 'item_match', 'claim_update', 'reward', 'system'
    related_item_id UUID REFERENCES items(id),
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Pinned threads table
CREATE TABLE pinned_threads (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    other_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Typing status table
CREATE TABLE typing_status (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    other_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    is_typing BOOLEAN DEFAULT FALSE,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for performance
CREATE INDEX idx_items_user_id ON items(user_id);
CREATE INDEX idx_items_status ON items(status);
CREATE INDEX idx_items_category ON items(category);
CREATE INDEX idx_items_location ON items USING GIST (ST_Point(longitude, latitude));
CREATE INDEX idx_claims_item_id ON claims(item_id);
CREATE INDEX idx_claims_status ON claims(status);
CREATE INDEX idx_chat_messages_item_id ON chat_messages(item_id);
CREATE INDEX idx_notifications_user_id ON notifications(user_id);

CREATE INDEX idx_pinned_threads_user_id ON pinned_threads(user_id);
CREATE INDEX idx_pinned_threads_item_id ON pinned_threads(item_id);
CREATE INDEX idx_typing_status_user_id ON typing_status(user_id);
CREATE INDEX idx_typing_status_item_id ON typing_status(item_id);

-- Row Level Security (RLS) Policies

-- Items policies
ALTER TABLE items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view all items" ON items FOR SELECT USING (true);
CREATE POLICY "Users can insert their own items" ON items FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own items" ON items FOR UPDATE USING (auth.uid() = user_id);

-- Item images policies
ALTER TABLE item_images ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view all item images" ON item_images FOR SELECT USING (true);
CREATE POLICY "Users can insert images for their items" ON item_images FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM items WHERE id = item_id AND user_id = auth.uid())
);

-- Claims policies
ALTER TABLE claims ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view claims for their items" ON claims FOR SELECT USING (
    EXISTS (SELECT 1 FROM items WHERE id = item_id AND user_id = auth.uid()) OR claimant_id = auth.uid()
);
CREATE POLICY "Users can insert claims" ON claims FOR INSERT WITH CHECK (auth.uid() = claimant_id);
CREATE POLICY "Item owners can update claims" ON claims FOR UPDATE USING (
    EXISTS (SELECT 1 FROM items WHERE id = item_id AND user_id = auth.uid())
);

CREATE POLICY "Claimants can confirm their own claim pickups" ON claims FOR UPDATE USING (
    claimant_id = auth.uid()
) WITH CHECK (
    claimant_id = auth.uid() AND status = 'approved'
);

-- Chat messages policies
ALTER TABLE chat_messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view messages for items they're involved in" ON chat_messages FOR SELECT USING (
    EXISTS (SELECT 1 FROM items WHERE id = item_id AND user_id = auth.uid()) OR sender_id = auth.uid() OR receiver_id = auth.uid()
);
CREATE POLICY "Users can send messages for items they're involved in" ON chat_messages FOR INSERT WITH CHECK (
    sender_id = auth.uid() AND (
        EXISTS (SELECT 1 FROM items WHERE id = item_id AND user_id = auth.uid()) OR
        EXISTS (SELECT 1 FROM claims WHERE item_id = item_id AND claimant_id = auth.uid())
    )
);

-- User profiles policies
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view all profiles" ON user_profiles FOR SELECT USING (true);
CREATE POLICY "Users can update their own profile" ON user_profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Users can insert their own profile" ON user_profiles FOR INSERT WITH CHECK (auth.uid() = id);

-- Notifications policies
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view their own notifications" ON notifications FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "System can insert notifications" ON notifications FOR INSERT WITH CHECK (true);

-- Pinned threads policies
ALTER TABLE pinned_threads ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view their own pinned threads" ON pinned_threads FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own pinned threads" ON pinned_threads FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete their own pinned threads" ON pinned_threads FOR DELETE USING (auth.uid() = user_id);

-- Typing status policies
ALTER TABLE typing_status ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view typing status for threads they're involved in" ON typing_status FOR SELECT USING (
    auth.uid() = user_id OR auth.uid() = other_user_id
);
CREATE POLICY "Users can insert their own typing status" ON typing_status FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own typing status" ON typing_status FOR UPDATE USING (auth.uid() = user_id);

-- Insert default categories
INSERT INTO categories (name, icon, color) VALUES
('Electronics', 'phone', '#0078D7'),
('Clothing', 'checkroom', '#FF6B6B'),
('Accessories', 'watch', '#4ECDC4'),
('Documents', 'description', '#45B7D1'),
('Keys', 'key', '#96CEB4'),
('Pets', 'pets', '#FFEAA7'),
('Vehicles', 'directions_car', '#DDA0DD'),
('Other', 'category', '#A8A8A8');

-- Create function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_items_updated_at BEFORE UPDATE ON items FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_claims_updated_at BEFORE UPDATE ON claims FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_user_profiles_updated_at BEFORE UPDATE ON user_profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_typing_status_updated_at BEFORE UPDATE ON typing_status FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Note: Storage policies for chat-attachments bucket must be set via Supabase Dashboard
-- Go to Storage > chat-attachments > Policies and add the following policies:
-- INSERT: bucket_id = 'chat-attachments' AND auth.role() = 'authenticated'
-- SELECT: bucket_id = 'chat-attachments' AND auth.role() = 'authenticated'
-- DELETE: bucket_id = 'chat-attachments' AND auth.role() = 'authenticated'