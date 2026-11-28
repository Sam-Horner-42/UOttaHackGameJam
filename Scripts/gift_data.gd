class_name GiftData
extends Resource
## Defines one type of gift: what it looks like, what it's worth, and how
## much warmth it gives when burned.

## Display name, e.g. "Toy Train".
@export var name: String
## The picture shown when the gift is unwrapped.
@export var texture: Texture2D
## How much Scrooge's profits go up when this gift is sent, and down when it's burned.
@export var value: int = 0
## Warmth gained by burning this gift.
@export var warmth: float = 0.0
## Rare gifts come in the special rare wrapping paper.
@export var is_rare: bool = false
## How often this gift shows up compared to others. 1 = normal,
## 0.5 = half as often, 2 = twice as often.
@export_range(0.0, 10.0, 0.05) var spawn_weight: float = 1.0
