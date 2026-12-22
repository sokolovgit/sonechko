import HearthCore
import SonechkoContent
@testable import SonechkoSave
import Testing

/// The app can close in the middle of anything. What the story was showing then comes back from the save.
@Suite struct Resuming {
    @Test func whoeverWasntMadeYetIsStillWaiting() {
        var progress = StoryProgress()
        progress.opened = 1
        #expect(progress.waiting(upTo: 0) == [.a, .b])
        progress.created = [.a]
        #expect(progress.waiting(upTo: 0) == [.b])
        progress.created = [.a, .b]
        #expect(progress.waiting(upTo: 2) == [.cat, .child])
        progress.created = [.a, .b, .cat, .child, .gran]
        #expect(progress.waiting(upTo: 4).isEmpty, "the child who has grown was made long ago")
    }

    @Test func aLessonCutShortIsStillWaiting() {
        let box = Trick.catBox("parcel.0"), train = Trick.train("toy.6")
        var progress = StoryProgress()
        #expect(progress.unseen([box, train]).isEmpty, "a save from before lessons were kept counts what it knows as seen")
        progress.lessons = [box]
        #expect(progress.unseen([box, train]) == [train])
    }

    @Test func aSaveFromBeforeKeepsItsLessonsUnknown() throws {
        var save = SaveFile.fresh()
        save.progress.lessons = nil
        #expect(try SaveFile(data: save.data()).progress.lessons == nil)
    }
}
