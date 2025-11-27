# Pro Scanner

A Flutter document scanning app with local database storage for scanned documents.

## Features

- Document scanning using flutter_doc_scanner
- Save scanned documents as PDF files
- Local SQLite database to store document history
- Image filtering and document enhancement
- Search functionality for your document collection
- Document sharing
- Thumbnail generation for easier document browsing
- Multi-page document scanning
- Dark mode support

## Installation

1. Clone this repository
2. Run `flutter pub get` to install dependencies
3. Make sure you have proper permissions configured for camera access:
   - For Android: Modify AndroidManifest.xml
   - For iOS: Modify Info.plist

## Usage

1. Launch the app
2. Tap the camera icon to start scanning
3. Capture document using the camera scanner
4. Edit, crop, and filter your document
5. Save the document with a title
6. Access your saved documents from the home screen
7. Search for documents using the search bar
8. View, share, or delete documents as needed

## Dependencies

- flutter_doc_scanner: For document scanning functionality
- sqflite: For local database storage
- path_provider: For file system access
- pdf: For PDF generation
- share_plus: For document sharing
- permission_handler: For handling device permissions
- provider: For state management

## License

This project is licensed under the MIT License.
