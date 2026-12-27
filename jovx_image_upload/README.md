# jovx_image_upload

Every picture either app uploads goes through `pickImageWithPreview`: pick, crop (when the kind has a
fixed ratio), preview as members will see it, confirm. Only a confirmed picture is returned; uploading
stays with the caller.

The package knows nothing about an app: the picker and the cropper are the app's native calls, and each
picture kind is an `ImageUploadSpec`. The apps keep their specs in `lib/core/media/` (Admin ad campaigns
beside their image rules in `features/sponsored_ads`).

Do not call a picker and upload its result directly. Add a spec and use the flow.

The picker tests in each app (`test/core/image_upload_guard_test.dart`) fail when a screen calls a native
picker without the flow.
