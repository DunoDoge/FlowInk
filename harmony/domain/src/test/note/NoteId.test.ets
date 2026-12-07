import { describe, it, expect } from '@ohos/hypium';
import { NOTE_ID_LENGTH, isLegacyNoteId } from '../../main/ets/note/NoteId';

export default function noteIdTest() {
  describe('NoteIdTest', () => {
    it('acceptsThirteenDigits', 0, () => {
      expect(NOTE_ID_LENGTH).assertEqual(13);
      expect(isLegacyNoteId('1700000000000')).assertTrue();
    });

    it('rejectsOtherLengths', 0, () => {
      expect(isLegacyNoteId('170000000000')).assertFalse();
      expect(isLegacyNoteId('17000000000000')).assertFalse();
      expect(isLegacyNoteId('')).assertFalse();
    });

    it('rejectsNonDigits', 0, () => {
      expect(isLegacyNoteId('170000000000a')).assertFalse();
      expect(isLegacyNoteId(' 700000000000')).assertFalse();
    });
  });
}
