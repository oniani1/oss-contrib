// REPRODUCER STARTER (pgrx)
// Replace this file with byte-identical copies of the suspect code
// from the target repo. Preserve module structure where possible.

use pgrx::prelude::*;

::pgrx::pg_module_magic!(name, version);

// ============ BEGIN COPIED CODE ============
// Paste the suspect code here exactly as it appears in the target.
// If the bug is across multiple files, reproduce the module structure:
//   mod suspect_module;
//   mod helpers;
// and copy those files into src/ with matching names.
// ============ END COPIED CODE ============

#[cfg(any(test, feature = "pg_test"))]
mod tests;

#[cfg(test)]
pub mod pg_test {
    pub fn setup(_options: Vec<&str>) {}

    #[must_use]
    pub fn postgresql_conf_options() -> Vec<&'static str> {
        vec![]
    }
}
