class_name NoticeDef
extends Resource
## How the cards that announce something behave.

## How long a card stays, without the time it takes to slide in and out.
@export var seconds: float = 0.0
## Most cards at once. There are fewer if the screen has no space for them.
@export var max_visible: int = 0
## What happens within this time of something else makes no new sound.
@export var merge_seconds: float = 0.0
