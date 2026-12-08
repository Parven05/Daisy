package daisy

import "core:fmt"
import sdl "vendor:sdl3"
import img "vendor:sdl3/image"

load_texture :: proc(tex_path: cstring) -> (surface: ^sdl.Surface, ok: bool) {
	loaded := img.Load(tex_path)
	if loaded == nil {
		fmt.eprintfln("Failed to load image", sdl.GetError())
		return
	}
	defer sdl.DestroySurface(loaded)

	surface = sdl.ConvertSurface(loaded, .RGBA32)
	if surface == nil {
		fmt.eprintfln("Surface failed to convert", sdl.GetError())
		return
	}

	sdl.FlipSurface(surface, .VERTICAL)

	ok = true
	return
}
