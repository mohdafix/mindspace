import 'dart:io';

enum AssistantAttachmentType { image, pdf }

class AssistantAttachment {
  final File file;
  final AssistantAttachmentType type;
  final String? fileName;
  
  // Stored base64 string for images, or extracted text for PDFs
  final String? extractedContent;
  
  AssistantAttachment({
    required this.file,
    required this.type,
    this.fileName,
    this.extractedContent,
  });
}

class AssistantInput {
  final String text;
  final List<AssistantAttachment> attachments;

  AssistantInput({
    required this.text,
    this.attachments = const [],
  });
}
