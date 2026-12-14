import XCTest

@testable import OpenFeature

final class EvaluationContextUpdateTests: XCTestCase {
    func testUpdateSingleAttributePreservesOtherValuesAndTargetingKey() {
        let api = OpenFeatureAPI()
        api.setEvaluationContext(
            evaluationContext: ImmutableContext(
                targetingKey: "user-123",
                structure: ImmutableStructure(attributes: [
                    "country": .string("US"),
                    "plan": .string("free"),
                ])
            ))

        api.updateEvaluationContext(key: "country", value: .string("CA"))

        let context = api.getEvaluationContext()
        XCTAssertEqual(context?.getTargetingKey(), "user-123")
        XCTAssertEqual(context?.getValue(key: "country")?.asString(), "CA")
        XCTAssertEqual(context?.getValue(key: "plan")?.asString(), "free")
    }

    func testMergeReplacesOnlySuppliedKeysAndAddsNewKeys() {
        let api = OpenFeatureAPI()
        api.setEvaluationContext(
            evaluationContext: ImmutableContext(
                targetingKey: "user-123",
                structure: ImmutableStructure(attributes: [
                    "country": .string("US"),
                    "plan": .string("free"),
                ])
            ))

        api.mergeEvaluationContext([
            "plan": .string("pro"),
            "language": .string("fr"),
        ])

        let context = api.getEvaluationContext()
        XCTAssertEqual(context?.getTargetingKey(), "user-123")
        XCTAssertEqual(context?.getValue(key: "country")?.asString(), "US")
        XCTAssertEqual(context?.getValue(key: "plan")?.asString(), "pro")
        XCTAssertEqual(context?.getValue(key: "language")?.asString(), "fr")
    }

    func testRemoveAttributePreservesOtherValuesAndTargetingKey() {
        let api = OpenFeatureAPI()
        api.setEvaluationContext(
            evaluationContext: ImmutableContext(
                targetingKey: "user-123",
                structure: ImmutableStructure(attributes: [
                    "country": .string("US"),
                    "language": .string("en"),
                ])
            ))

        api.removeEvaluationContextAttribute(key: "language")

        let context = api.getEvaluationContext()
        XCTAssertEqual(context?.getTargetingKey(), "user-123")
        XCTAssertEqual(context?.getValue(key: "country")?.asString(), "US")
        XCTAssertNil(context?.getValue(key: "language"))
    }

    func testUpdateWithoutExistingContextCreatesOne() {
        let api = OpenFeatureAPI()

        api.updateEvaluationContext(key: "country", value: .string("US"))

        let context = api.getEvaluationContext()
        XCTAssertEqual(context?.getTargetingKey(), "")
        XCTAssertEqual(context?.getValue(key: "country")?.asString(), "US")
    }

    func testConcurrentUpdatesDoNotLoseKeys() {
        let api = OpenFeatureAPI()

        DispatchQueue.concurrentPerform(iterations: 20) { index in
            api.updateEvaluationContext(key: "key-\(index)", value: .integer(Int64(index)))
        }

        let context = api.getEvaluationContext()
        XCTAssertEqual(context?.keySet().count, 20)
        for index in 0..<20 {
            XCTAssertEqual(context?.getValue(key: "key-\(index)")?.asInteger(), Int64(index))
        }
    }

    func testAsyncCounterpartsUpdateContext() async {
        let api = OpenFeatureAPI()

        await api.updateEvaluationContextAndWait(key: "country", value: .string("US"))
        await api.mergeEvaluationContextAndWait(["plan": .string("pro")])
        await api.removeEvaluationContextAttributeAndWait(key: "country")

        let context = api.getEvaluationContext()
        XCTAssertNil(context?.getValue(key: "country"))
        XCTAssertEqual(context?.getValue(key: "plan")?.asString(), "pro")
    }
}
