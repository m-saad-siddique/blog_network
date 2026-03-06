-- Create the storage bucket
insert into storage.buckets (id, name, public)
values ('public_assets', 'public_assets', true)
on conflict (id) do nothing;

-- Set up RLS policies
create policy "Public Access"
on storage.objects for select
using ( bucket_id = 'public_assets' );

create policy "Authenticated users can upload"
on storage.objects for insert
with check ( bucket_id = 'public_assets' and auth.role() = 'authenticated' );

create policy "Users can update their own uploads"
on storage.objects for update
using ( bucket_id = 'public_assets' and auth.uid() = owner )
with check ( bucket_id = 'public_assets' and auth.uid() = owner );

create policy "Users can delete their own uploads"
on storage.objects for delete
using ( bucket_id = 'public_assets' and auth.uid() = owner );
