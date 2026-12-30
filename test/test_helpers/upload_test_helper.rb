module UploadTestHelper
  PNG = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==")
  PDF = "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n".b

  def upload(name, content, type = "application/octet-stream")
    file = Tempfile.new("upload", binmode: true)
    file.write(content)
    file.rewind
    Rack::Test::UploadedFile.new(file, type, true, original_filename: name)
  end

  def png(name = "photo.png") = upload(name, PNG, "image/png")
  def pdf(name = "quote.pdf") = upload(name, PDF, "application/pdf")

  # Adds a file without going through a page.
  def attach_to(story, user:, comment: nil, name: "photo.png", content: PNG, type: "image/png")
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(content), filename: name, content_type: type, identify: false)
    StoryFile.create!(story: story, comment: comment, user: user, file: blob)
  end
end

ActiveSupport.on_load(:active_support_test_case) { include UploadTestHelper }
