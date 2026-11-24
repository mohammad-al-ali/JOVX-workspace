# JOVX Member v0.16.26 — Partners Release Cleanup

- Build base: v0.16.25 RC.
- Partner cards now de-duplicate by partner UUID in repository, cache, and presentation.
- Partner image URLs are accepted only from the public Supabase `partner-images` bucket.
- Third-party/random image providers and temporary image proxies are ignored and fall back to the branded category placeholder.
- Public catalog refreshes in the background on app boot so backend partner/image updates do not remain stale for the 24h cache window.
- Grid cards have stable ValueKeys by partner UUID.
- Backend cleanup: only Siwa currently has a controlled Supabase partner image; all other active partner `image_url` values are null until a real image is uploaded.
