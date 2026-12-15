/// Away from a tab's list for longer than this, the member finds it fresh when
/// coming back (owner decision 2026-12-14, the Partners page; 2026-12-15, the
/// Store); within it, the same results stay. One number for every tab that
/// does this.
const jovxTabStaleAfter = Duration(seconds: 5);
