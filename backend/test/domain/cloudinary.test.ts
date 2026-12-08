import { cloudinarySignature } from '../../../supabase/functions/_shared/domain/cloudinary.ts';

test('Cloudinary signature matches the documented example', () => {
  // Example from Cloudinary's "Generating authentication signatures" docs.
  const sig = cloudinarySignature(
    { eager: 'w_400,h_300,c_pad|w_260,h_200,c_crop', public_id: 'sample_image', timestamp: 1315060510 },
    'abcd',
  );
  expect(sig).toBe('bfd09f95f331f558cbd1320e67aa8d488770583e');
});
