#[pgrx::pg_schema]
mod tests {
    use pgrx::prelude::*;

    // Regression test for the bug under investigation.
    // Pre-fix: this test should FAIL with the bug's symptom.
    // Post-fix: this test should PASS.
    #[pg_test]
    fn regression_reproduces_bug() {
        // Example for pg_grpc Empty decoder bug:
        //
        // let result = crate::grpc_call(
        //     "grpcbin:9000",
        //     "grpcbin.GRPCBin/Empty",
        //     pgrx::JsonB(serde_json::json!({})),
        //     None, None,
        // );
        // assert_eq!(result.0, serde_json::json!({}));
        //
        // Adapt to the specific bug in the target.
        todo!("replace with bug-specific test");
    }
}
