//
//  PlayerInitialsTests.swift
//  SubTimerTests
//

@testable import SubTimer
import Testing

struct PlayerInitialsTests {
    @Test func oneWordGivesOneInitial() {
        #expect(PlayerInitials.from("Ava") == "A")
    }

    @Test func twoWordsGiveFirstAndLastInitials() {
        #expect(PlayerInitials.from("Ava Chen") == "AC")
    }

    @Test func moreWordsUseTheFirstAndLast() {
        #expect(PlayerInitials.from("Mia Rose Lopez") == "ML")
    }

    @Test func initialsAreUppercased() {
        #expect(PlayerInitials.from("jo de la cruz") == "JC")
    }

    @Test func extraWhitespaceIsIgnored() {
        #expect(PlayerInitials.from("  Sam   Ortiz \n") == "SO")
    }

    @Test func emptyOrBlankNameHasNoInitials() {
        #expect(PlayerInitials.from("").isEmpty)
        #expect(PlayerInitials.from("   ").isEmpty)
    }

    @Test func emojiStaysWhole() {
        #expect(PlayerInitials.from("🦄") == "🦄")
        #expect(PlayerInitials.from("🦄 Sam") == "🦄S")
        // A family emoji is several scalars joined by zero-width joiners.
        #expect(PlayerInitials.from("Lee 👨‍👩‍👧") == "L👨‍👩‍👧")
    }

    @Test func accentedLettersKeepTheirAccent() {
        #expect(PlayerInitials.from("élodie Ñúñez") == "ÉÑ")
    }
}
