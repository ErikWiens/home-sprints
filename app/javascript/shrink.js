// Photos are redrawn at no more than LONGEST pixels on the long side. Redrawing
// also drops what the camera hid in the file, such as where it was taken.
const LONGEST = 2500
const PHOTO = /^image\/(jpeg|heic|heif)$/
const PHOTO_NAME = /\.(jpe?g|heic|heif)$/i

export async function shrink(file) {
  const photo = PHOTO.test(file.type) || (!file.type && PHOTO_NAME.test(file.name))
  const still = file.type === "image/png" || file.type === "image/webp"
  if (!photo && !still) return file

  const image = await load(file)
  const scale = Math.min(1, LONGEST / Math.max(image.naturalWidth, image.naturalHeight))
  if (still && scale === 1) return file

  const canvas = document.createElement("canvas")
  canvas.width = Math.round(image.naturalWidth * scale)
  canvas.height = Math.round(image.naturalHeight * scale)
  canvas.getContext("2d").drawImage(image, 0, 0, canvas.width, canvas.height)
  const type = photo ? "image/jpeg" : "image/png"
  const blob = await new Promise(resolve => canvas.toBlob(resolve, type, 0.85))
  if (!blob) throw new Error("unreadable")
  return new File([blob], file.name.replace(/\.[^.]*$/, "") + (photo ? ".jpg" : ".png"), { type })
}

async function load(file) {
  const url = URL.createObjectURL(file)
  try {
    const image = new Image()
    image.src = url
    await image.decode()
    return image
  } catch {
    throw new Error("unreadable")
  } finally {
    URL.revokeObjectURL(url)
  }
}
