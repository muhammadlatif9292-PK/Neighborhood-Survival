class_name ChunkLibrary
extends Resource

@export var chunks: Array[ChunkDefinition] = []


func get_chunk(chunk_id: StringName) -> ChunkDefinition:
	for c in chunks:
		if c != null and c.chunk_id == chunk_id:
			return c
	return null


func has_chunk(chunk_id: StringName) -> bool:
	return get_chunk(chunk_id) != null


func get_sorted_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for c in chunks:
		if c != null and not String(c.chunk_id).is_empty():
			ids.append(c.chunk_id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func get_sorted_chunks() -> Array[ChunkDefinition]:
	var valid_chunks: Array[ChunkDefinition] = []
	for c in chunks:
		if c != null:
			valid_chunks.append(c)
	valid_chunks.sort_custom(func(a: ChunkDefinition, b: ChunkDefinition) -> bool: return String(a.chunk_id) < String(b.chunk_id))
	return valid_chunks
