import XCTest

final class ScopeReceiptUITests: XCTestCase {
    @MainActor func testCreateFreezeRecordReplyAndDelete() throws {
        let app = launchApp()
        openSyntheticReview(in: app, reference: "SYNTHETIC-27")
        let revisedAmount = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "USD 265.00")).firstMatch
        scrollTo(revisedAmount, in: app) // QuotedAmount combines its caption and value; List content can be offscreen.
        XCTAssertTrue(revisedAmount.exists)
        app.buttons["review.freeze"].tap()
        XCTAssertTrue(app.buttons["version.export"].waitForExistence(timeout: 5))
        let reply = app.buttons["version.reply"]
        scrollTo(reply, in: app)
        reply.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Not independently verified")).firstMatch.waitForExistence(timeout: 5))
        let choice = app.buttons["reply.choice"]
        let channel = app.buttons["reply.channel"]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        XCTAssertTrue(channel.exists)
        XCTAssertTrue(choice.label.contains("Choose explicitly") || (choice.value as? String) == "Choose explicitly")
        XCTAssertTrue(channel.label.contains("Choose channel") || (channel.value as? String) == "Choose channel")
        XCTAssertFalse(app.buttons["reply.save"].isEnabled)
        choice.tap()
        app.buttons["Additional work requested"].tap()
        channel.tap()
        app.buttons["Phone call"].tap()
        let codeInput = app.textFields["reply.code.input"]
        scrollTo(codeInput, in: app)
        codeInput.tap()
        let displayedCode = app.staticTexts["reply.code"].label
        codeInput.typeText(displayedCode.replacingOccurrences(of: "Reply code: ", with: ""))
        let note = app.descendants(matching: .any).matching(identifier: "reply.note").firstMatch
        scrollTo(note, in: app)
        note.tap()
        note.typeText("Synthetic phone reply recorded by the operator")
        XCTAssertFalse(app.buttons["reply.save"].isEnabled, "A written note must not bypass exact-version confirmation")
        let confirmation = app.switches["reply.confirm-version"]
        scrollTo(confirmation, in: app)
        confirmation.tap()
        let saveNote = app.buttons["reply.save"]
        XCTAssertTrue(saveNote.isEnabled)
        saveNote.tap()
        XCTAssertTrue(app.staticTexts["Synthetic phone reply recorded by the operator"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["version.close"].tap()
        app.buttons["editor.close"].tap()
        app.staticTexts["SYNTHETIC-27"].firstMatch.tap()
        app.buttons["job.actions"].tap()
        app.buttons["job.delete.open"].tap()
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["SYNTHETIC-27"].firstMatch.exists)
        app.buttons["job.actions"].tap()
        app.buttons["job.delete.open"].tap()
        app.buttons["job.delete.confirm"].tap()
        XCTAssertTrue(app.buttons["jobs.new.empty"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["SYNTHETIC-27"].exists)
    }

    @MainActor func testNewSavedRequestIsRevealedWhenStartedFromArchived() {
        let app = launchApp()
        let visibility = app.segmentedControls["jobs.visibility"]
        visibility.buttons["Archived"].tap()
        createSavedDraft(in: app, reference: "VISIBLE-AFTER-ARCHIVE")
        XCTAssertTrue(app.staticTexts["VISIBLE-AFTER-ARCHIVE"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(visibility.buttons["Active"].isSelected)
    }

    @MainActor func testCancelingUnsavedRequestPreservesArchivedFilter() {
        let app = launchApp()
        let visibility = app.segmentedControls["jobs.visibility"]
        visibility.buttons["Archived"].tap()
        app.buttons["jobs.new.toolbar"].tap()
        XCTAssertTrue(app.textFields["editor.reference"].waitForExistence(timeout: 5))
        app.buttons["editor.close"].tap()
        XCTAssertTrue(app.buttons["jobs.show-active"].waitForExistence(timeout: 5))
        XCTAssertTrue(visibility.buttons["Archived"].isSelected)
    }

    @MainActor func testNewSavedRequestClearsNonmatchingSearch() {
        let app = launchApp()
        app.swipeDown() // Reveal the native searchable field if initially collapsed.
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("never-matches-this-request")
        if app.keyboards.buttons["Search"].exists { app.keyboards.buttons["Search"].tap() }
        createSavedDraft(in: app, reference: "REVEALED-NEW-REQUEST")
        XCTAssertTrue(app.staticTexts["REVEALED-NEW-REQUEST"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["No matching jobs"].exists)
    }

    @MainActor func testOutsideReplyCancelRequiresExplicitDiscard() {
        let app = launchApp()
        openSyntheticReview(in: app, reference: "NOTE-DISCARD")
        app.buttons["review.freeze"].tap()
        let reply = app.buttons["version.reply"]
        XCTAssertTrue(app.buttons["version.export"].waitForExistence(timeout: 5))
        scrollTo(reply, in: app)
        reply.tap()
        let note = app.descendants(matching: .any).matching(identifier: "reply.note").firstMatch
        scrollTo(note, in: app)
        note.tap()
        note.typeText("Unsaved operator note")
        app.buttons["reply.cancel"].tap()
        XCTAssertTrue(app.buttons["reply.discard.confirm"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(note.exists, "Canceling the discard must leave the editing buffer intact")
        XCTAssertEqual(note.value as? String, "Unsaved operator note")
        app.buttons["reply.cancel"].tap()
        app.buttons["reply.discard.confirm"].tap()
        XCTAssertTrue(app.buttons["version.export"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Unsaved operator note"].exists)
    }

    @MainActor func testHelpExplainsNoRemoteApprovalAndNoDataUpload() {
        let app = launchApp()
        app.buttons["jobs.help"].tap()
        XCTAssertTrue(app.staticTexts["Local-only Stage A"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No remote approval service"].exists)
    }

    @MainActor func testSimilarRequestCopiesOnlyReusableScopeAndStartsUnsaved() {
        let app = launchApp()
        app.buttons["jobs.new.toolbar"].tap()
        let reference = app.textFields["editor.reference"]
        XCTAssertTrue(reference.waitForExistence(timeout: 5))
        reference.tap()
        reference.typeText("TEMPLATE-SOURCE")
        let baseline = app.descendants(matching: .any).matching(identifier: "editor.original-scope").firstMatch
        scrollTo(baseline, in: app)
        baseline.tap()
        baseline.typeText("Recurring kitchen clean; refrigerator interior excluded.")
        let exclusions = app.descendants(matching: .any).matching(identifier: "editor.exclusions").firstMatch
        scrollTo(exclusions, in: app)
        exclusions.tap()
        exclusions.typeText("Refrigerator interior remains excluded.")
        app.buttons["editor.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved on this device"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["editor.close"].tap()
        app.staticTexts["TEMPLATE-SOURCE"].firstMatch.tap()
        app.buttons["job.start-similar"].tap()

        XCTAssertTrue(app.staticTexts["Fresh request from TEMPLATE-SOURCE"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Not saved yet"].exists)
        let copiedBaseline = app.descendants(matching: .any).matching(identifier: "editor.original-scope").firstMatch
        XCTAssertTrue(copiedBaseline.waitForExistence(timeout: 5))
        XCTAssertEqual(copiedBaseline.value as? String, "Recurring kitchen clean; refrigerator interior excluded.")
        XCTAssertEqual(app.textFields["editor.reference"].value as? String, "Required before freezing")
        let copiedExclusions = app.descendants(matching: .any).matching(identifier: "editor.exclusions").firstMatch
        scrollTo(copiedExclusions, in: app)
        XCTAssertEqual(copiedExclusions.value as? String, "Refrigerator interior remains excluded.")
    }

    @MainActor func testCustomerPreviewUsesFrozenTextAndCloseLeavesReplyEmpty() {
        let app = launchApp()
        openSyntheticReview(in: app, reference: "PRIVATE-JOB-27")
        app.buttons["review.freeze"].tap()
        let preview = app.buttons["version.message"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        scrollTo(preview, in: app)
        let codeLabel = app.staticTexts["version.reply-code"].label
        preview.tap()
        let message = app.staticTexts["message.text"]
        XCTAssertTrue(message.waitForExistence(timeout: 5))
        let text = message.label
        XCTAssertTrue(text.hasPrefix("Scope request · V1-"))
        let code = String(text.dropFirst("Scope request · ".count).prefix(11))
        XCTAssertTrue(codeLabel.contains(code))
        XCTAssertTrue(text.contains("A — Add work:"))
        XCTAssertTrue(text.contains("Total: USD 265.00."))
        XCTAssertTrue(text.contains("B — Keep original scope."))
        XCTAssertTrue(text.contains("Total: USD 220.00."))
        XCTAssertTrue(text.contains("No reply is not approval"))
        XCTAssertFalse(text.contains("PRIVATE-JOB-27"))
        XCTAssertFalse(text.contains("Sample customer"))
        XCTAssertTrue(app.buttons["message.share"].isEnabled)
        app.buttons["message.close"].tap()
        XCTAssertTrue(app.staticTexts["No outside reply recorded for this version."].waitForExistence(timeout: 5))
        let reply = app.buttons["version.reply"]
        scrollTo(reply, in: app)
        reply.tap()
        XCTAssertTrue(app.staticTexts["reply.code"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["reply.code"].label.contains(code))
        XCTAssertFalse(app.buttons["reply.save"].isEnabled)
    }

    @MainActor func testEarlierVersionKeepsRecordsButCannotStartNewMessage() {
        let app = launchApp()
        openSyntheticReview(in: app, reference: "HISTORY-27")
        app.buttons["review.freeze"].tap()
        XCTAssertTrue(app.buttons["version.message"].waitForExistence(timeout: 5))
        let firstCode = app.staticTexts["version.reply-code"].label
        app.buttons["version.close"].tap()
        XCTAssertTrue(app.buttons["editor.review"].waitForExistence(timeout: 5))
        app.buttons["editor.review"].tap()
        XCTAssertTrue(app.buttons["review.freeze"].waitForExistence(timeout: 5))
        app.buttons["review.freeze"].tap()
        XCTAssertTrue(app.buttons["version.message"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["version.reply-code"].label.contains("V2-"))
        app.buttons["version.close"].tap()
        app.buttons["editor.close"].tap()
        app.staticTexts["HISTORY-27"].firstMatch.tap()
        let first = app.descendants(matching: .any).matching(identifier: "job.version.1").firstMatch
        scrollTo(first, in: app)
        first.tap()
        XCTAssertTrue(app.staticTexts["version.earlier"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["version.reply-code"].label, firstCode)
        XCTAssertFalse(app.buttons["version.message"].exists)
        XCTAssertTrue(app.buttons["version.export"].isEnabled)
        scrollTo(app.buttons["version.reply"], in: app)
    }

    @MainActor private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitest-memory"]
        app.launch()
        XCTAssertTrue(app.buttons["jobs.new.toolbar"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor private func createSavedDraft(in app: XCUIApplication, reference: String) {
        app.buttons["jobs.new.toolbar"].tap()
        let input = app.textFields["editor.reference"]
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        input.tap()
        input.typeText(reference)
        app.buttons["editor.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved on this device"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["editor.close"].tap()
    }

    @MainActor private func openSyntheticReview(in app: XCUIApplication, reference: String) {
        app.buttons["jobs.new.toolbar"].tap()
        let input = app.textFields["editor.reference"]
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        input.tap()
        input.typeText(reference)
        let example = app.buttons["editor.example.open"]
        scrollTo(example, in: app)
        example.tap()
        app.buttons["editor.example.confirm"].tap()
        app.buttons["editor.save"].tap()
        app.buttons["editor.review"].tap()
        XCTAssertTrue(app.buttons["review.freeze"].waitForExistence(timeout: 5))
    }

    @MainActor private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "Expected control did not become hittable")
    }
}
