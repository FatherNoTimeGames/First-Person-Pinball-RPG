extends RefCounted
## Shared by gameplay, the first-person laser and the overhead map.
## Coordinates are distance from the start wall, then offset right of center.


static func project(world: Vector3) -> Vector2:
	return Vector2(-world.z, world.x)


static func world_at(point: Vector2, height: float) -> Vector3:
	return Vector3(point.y, height, -point.x)
