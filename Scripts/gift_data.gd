class_name GiftData
extends Resource
## Defines one type of gift: what it looks like, what it's worth, and how
## much warmth it gives when burned.

## Display name, e.g. "Toy Train".
@export var name: String
## The picture shown when the gift is unwrapped.
@export var texture: Texture2D
## Money earned for sending this gift along.
@export var value: int = 0
## Warmth gained by burning this gift.
@export var warmth: float = 0.0