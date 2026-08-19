import SwiftUI
import XCTest
@testable import DeveloperSignatureKit

final class SignedSignaturePlaybackTests: XCTestCase {
    func testPlaybackEndpointsAreNormalizedAndDeterministic() throws {
        let playback = SignedSignaturePlayback("Andreas")
        let start = try XCTUnwrap(playback.normalizedPenTip(at: 0))
        let end = try XCTUnwrap(playback.normalizedPenTip(at: 1))

        XCTAssertEqual(start, playback.normalizedPenTip(at: 0))
        XCTAssertEqual(end, playback.normalizedPenTip(at: 1))
        XCTAssertTrue((0...1).contains(start.x))
        XCTAssertTrue((0...1).contains(end.x))
        XCTAssertEqual(playback.aspectRatio, SignedSignaturePlayback("Andreas").aspectRatio)
    }

    func testPlaybackClampsNonFiniteAndOutOfRangeProgress() {
        let playback = SignedSignaturePlayback("Ink")
        XCTAssertEqual(playback.normalizedPenTip(at: -.infinity), playback.normalizedPenTip(at: 0))
        XCTAssertEqual(playback.normalizedPenTip(at: .nan), playback.normalizedPenTip(at: 0))
        XCTAssertEqual(playback.normalizedPenTip(at: -2), playback.normalizedPenTip(at: 0))
        XCTAssertEqual(playback.normalizedPenTip(at: .infinity), playback.normalizedPenTip(at: 1))
        XCTAssertEqual(playback.normalizedPenTip(at: 2), playback.normalizedPenTip(at: 1))
    }

    func testEmptyAndUnsupportedOnlyPlaybackHasNoPenTip() {
        for text in ["", "   ", "123!"] {
            let playback = SignedSignaturePlayback(text)
            XCTAssertFalse(playback.hasDrawableInk)
            XCTAssertNil(playback.normalizedPenTip(at: 0.5))
        }
    }

    func testUnsupportedCharactersConsumeNoProgress() {
        let supported = SignedSignaturePlayback("AI")
        let mixed = SignedSignaturePlayback("A2I")
        XCTAssertEqual(mixed.unsupportedCharacters, ["2"])
        XCTAssertEqual(mixed.normalizedPenTip(at: 0.5), supported.normalizedPenTip(at: 0.5))
    }

    func testCommaIsSupportedForAndreasSignature() {
        let text = "Hi, I’m Andreas Ink."
        let playback = SignedSignaturePlayback(text)
        XCTAssertTrue(SignedSignatureAlphabet.canRender(text))
        XCTAssertEqual(playback.unsupportedCharacters, [])
        XCTAssertTrue(playback.hasDrawableInk)
    }

    func testOrderedStrokesRetainPenLifts() throws {
        let playback = SignedSignaturePlayback("HI")
        let strokes = playback.plan.strokes
        XCTAssertGreaterThan(strokes.count, 2)
        XCTAssertTrue(zip(strokes, strokes.dropFirst()).allSatisfy { first, second in
            first.startLength + first.length == second.startLength
        })
        let firstEnd = try XCTUnwrap(strokes.first?.points.last)
        let secondStart = try XCTUnwrap(strokes.dropFirst().first?.points.first)
        XCTAssertNotEqual(firstEnd, secondStart)

        let firstBoundary = strokes[0].length / playback.plan.totalLength
        let expectedJump = CGPoint(
            x: min(max(secondStart.x / playback.plan.width, 0), 1),
            y: min(max(secondStart.y, 0), 1)
        )
        XCTAssertEqual(playback.normalizedPenTip(at: firstBoundary), expectedJump)
    }

    func testMixedCapFixtureKeepsOrderedStrokesInTheirCapPaths() {
        func stroke(_ x: CGFloat, cap: SignedSignatureLineCap, start: CGFloat) -> SignedSignaturePlaybackPlan.Stroke {
            SignedSignaturePlaybackPlan.Stroke(
                points: [CGPoint(x: x, y: 0), CGPoint(x: x + 1, y: 0)],
                cumulativeLengths: [0, 1],
                startLength: start,
                length: 1,
                lineCap: cap
            )
        }
        let plan = SignedSignaturePlaybackPlan(
            testStrokes: [
                stroke(0, cap: .round, start: 0),
                stroke(10, cap: .flat, start: 1),
                stroke(20, cap: .round, start: 2)
            ],
            width: 21
        )

        XCTAssertEqual(plan.strokes.map(\.lineCap), [.round, .flat, .round])
        XCTAssertEqual(plan.path(through: 1, lineCap: .round, scale: 1, yOffset: 0).boundingRect, CGRect(x: 0, y: 0, width: 21, height: 0))
        XCTAssertEqual(plan.path(through: 1, lineCap: .flat, scale: 1, yOffset: 0).boundingRect, CGRect(x: 10, y: 0, width: 1, height: 0))
    }

    @MainActor
    func testExplicitPlaybackViewCanBeConstructed() {
        let playback = SignedSignaturePlayback("Taylor")
        _ = SignedSignatureView(playback: playback, revealProgress: 0.5, color: .blue, lineWidth: 3)
    }
}
