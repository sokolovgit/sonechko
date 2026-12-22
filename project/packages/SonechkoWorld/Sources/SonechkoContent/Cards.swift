import HearthCore

/// A printed card from somebody in town. One comes for every finished piece of furniture.
public struct Card: Sendable {
    public let from: String, text: String
}

extension Story {
    /// What a piece is called once it stands there.
    public static let pieceNames: [ProjectID: String] = [
        "curtains": "Curtains", "shelf": "Shelf", "table": "Little table", "jar": "Bedside table", "bed": "Bed", "rug": "Rug", "pictures": "Picture wall", "stove": "Stove", "armchair": "Armchair",
        "sink": "Sink", "cooker": "Cooker", "catbed": "Cat bed", "herbs": "Herbs", "dresser": "Dresser", "pendant": "Lamp", "ktable": "Kitchen table", "teacorner": "Tea corner", "larder": "Larder",
        "wallpaper": "Wallpaper", "cot": "Cot", "mobile": "Mobile", "rocker": "Rocking chair", "changing": "Changing table", "playmat": "Playmat", "toyshelf": "Toy shelf", "nightlight": "Moon lamp", "horse": "Rocking horse",
        "attbed": "Attic bed", "windowseat": "Window seat", "bookcase": "Bookcase", "hearth": "Fireplace", "desk": "Writing desk", "gramophone": "Gramophone", "clock": "Tall clock", "wingchair": "Wing chair", "telescope": "Telescope",
        "gate": "Gate", "beds": "Flower beds", "gbench": "Garden bench", "birdbath": "Birdbath", "swing": "Swing", "veg": "Vegetable patch", "lanterns": "Lanterns", "longtable": "Long table", "feast": "The feast",
    ]

    public static func card(_ project: ProjectID) -> Card { cards[project] ?? Card(from: "The postman", text: "Nothing to carry today. I came by anyway.") }

    static let cards: [ProjectID: Card] = [
        "curtains": Card(from: "The bus driver", text: "I used to wave at your window. Now I wave at your curtains. Very smart."),
        "shelf": Card(from: "The woman with the ladder", text: "A shelf! And it's level. I looked from the top of my ladder."),
        "table": Card(from: "The baker", text: "A table means breakfast. Breakfast means me."),
        "jar": Card(from: "The postman", text: "I could read the number on your gate tonight. Thank you for the light."),
        "bed": Card(from: "The baker", text: "The whole street sleeps better, knowing you have a bed."),
        "rug": Card(from: "The postman", text: "Is it the rug I carried up the hill? It was heavier than it looks. Worth it."),
        "pictures": Card(from: "The frame maker", text: "Crooked is fine. Straight is fine. Empty would have been a pity."),
        "stove": Card(from: "The chimney sweep", text: "Your smoke goes straight up. That's good luck. It's also good work, if I may say so."),
        "armchair": Card(from: "The bus driver", text: "An armchair by the window! I slowed down to look. Nobody complained."),

        "sink": Card(from: "The plumber", text: "No drips. I listened for ten minutes. Enjoy the water."),
        "cooker": Card(from: "The baker", text: "Welcome to the trade. If it burns, call it rustic."),
        "catbed": Card(from: "The fishmonger", text: "I hear there are three of you now. There's always something left over at five."),
        "herbs": Card(from: "The greengrocer", text: "Don't water them too much. Don't talk to them too little."),
        "dresser": Card(from: "The potter", text: "Your cups have a house of their own. Mine still live in a box. They've heard about yours."),
        "pendant": Card(from: "The postman", text: "One light over one table. From the road it looks like a painting."),
        "ktable": Card(from: "The choir", text: "Room for four? We are eleven. We'll bring chairs."),
        "teacorner": Card(from: "The bus driver", text: "On Thursdays my break is twenty minutes long. I mention it for no reason."),
        "larder": Card(from: "The greengrocer", text: "Full shelves! I've never been so proud of a potato."),

        "wallpaper": Card(from: "The paint shop", text: "Thank you for not choosing beige. We talk about you often."),
        "cot": Card(from: "The woman with the ladder", text: "A cot takes six screws and two opinions. Well done, both of you."),
        "mobile": Card(from: "The kite maker", text: "Something that hangs in the air and turns. You understand my whole life."),
        "rocker": Card(from: "The choir", text: "We know four lullabies. We know them loudly."),
        "changing": Card(from: "The pharmacist", text: "You'll need more cloths. Whatever number you're thinking of, more."),
        "playmat": Card(from: "The postman", text: "I put the parcel down quietly. Somebody was asleep on the floor, and it had whiskers."),
        "toyshelf": Card(from: "The toymaker", text: "They like to sit together. Just don't put the bear next to the drum."),
        "nightlight": Card(from: "The night bus", text: "We pass at ten past two. Your little moon is on. So are we. Good night."),
        "horse": Card(from: "The blacksmith", text: "This one needs no shoes. I checked."),

        "attbed": Card(from: "The baker", text: "Somebody new under the roof? Then it's the big loaf on Saturday."),
        "windowseat": Card(from: "The kite maker", text: "You can see my kites from up there. If one is upside down, that's on purpose."),
        "bookcase": Card(from: "The library van", text: "Forty boxes! We only have thirty-eight. May we come and borrow?"),
        "hearth": Card(from: "The chimney sweep", text: "Two chimneys now. I've bought a second hat."),
        "desk": Card(from: "The postman", text: "A letter desk! Finally, some traffic in the other direction."),
        "gramophone": Card(from: "The choir", text: "We heard it. We danced. The bus had to wait."),
        "clock": Card(from: "The clockmaker", text: "It coughs because it's old, not because it's wrong. Let it finish."),
        "wingchair": Card(from: "The library van", text: "A good chair makes a book twice as long. That's a compliment."),
        "telescope": Card(from: "The night bus", text: "If you look down a little, those two small moons are us."),

        "gate": Card(from: "The postman", text: "It opens! It closes! I went through it five times."),
        "beds": Card(from: "The greengrocer", text: "Don't step on the third row. You'll see why in June."),
        "gbench": Card(from: "The bus driver", text: "A bench with a view of my bus stop. Or a bus stop with a view of your bench."),
        "birdbath": Card(from: "The beekeeper", text: "Mine came home late today, and very clean."),
        "swing": Card(from: "The kite maker", text: "Higher. That's all. Higher."),
        "veg": Card(from: "The greengrocer", text: "I hear your first carrot has two legs. Frame it."),
        "lanterns": Card(from: "The night bus", text: "We stopped for a moment, all of us, with the engine off."),
        "longtable": Card(from: "The choir", text: "Is it long enough for eleven? We've measured ourselves."),
        "feast": Card(from: "The baker", text: "I'm bringing the bread. Everybody's bringing everybody."),
    ]
}

extension Story {
    /// What's said when everybody has sat down. `{it}` is the dish.
    public static let atTable = [
        "{it}! Who do I have to hug?", "Nobody talk for a minute. I'm eating with my whole face.", "I'll have what's left of everybody's.", "{it}, and all of us at one table. That's the whole plan.",
        "Is there more? There's always more. I checked.", "{cat} has already had some. {cat} says no.", "This is how I want every evening to smell.", "I was full. {it} had other plans.",
    ]
    /// What somebody says in something new.
    public static let sewn = [
        "It fits. How does it fit?", "I'm wearing it to the shops. And to bed.", "Somebody made this. For me.", "Look what it does when I turn.",
        "I'll never spill anything again. Probably.", "Is there a mirror? Is there a bigger mirror?", "I used to be somebody without this. Strange times.",
        "Don't hug me yet. All right, hug me.",
    ]
}
