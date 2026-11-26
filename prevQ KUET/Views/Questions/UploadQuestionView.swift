import SwiftUI
import PhotosUI

/// Used for both uploading a new question and editing an existing one.
struct UploadQuestionView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var questionVM: QuestionViewModel
    @Environment(\.dismiss) private var dismiss

    var editing: Question? = nil
    var onFinish: (() -> Void)? = nil

    @State private var department = ""
    @State private var courseCode = ""
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var examType: ExamType = .termFinal
    @State private var note = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var previewImage: UIImage?
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showSuccess = false
    @State private var didSetup = false

    private let departments = CourseLoader.departments
    private let years = Array((2010...Calendar.current.component(.year, from: Date())).reversed())

    private var isEditing: Bool { editing != nil }
    private var coursesForDept: [Course] {
        departments.first { $0.code == department }?.courses ?? []
    }
    private var selectedCourse: Course? {
        coursesForDept.first { $0.code == courseCode }
    }

    var body: some View {
        Form {
            Section("Course") {
                Picker("Department", selection: $department) {
                    ForEach(departments) { dept in
                        Text(dept.name).tag(dept.code)
                    }
                }
                Picker("Course", selection: $courseCode) {
                    ForEach(coursesForDept) { course in
                        Text("\(course.code) – \(course.title)").tag(course.code)
                    }
                }
            }

            Section("Exam") {
                Picker("Exam Type", selection: $examType) {
                    ForEach(ExamType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Year", selection: $year) {
                    ForEach(years, id: \.self) { y in
                        Text(String(y)).tag(y)
                    }
                }
            }

            Section {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(previewImage == nil ? "Select Question Photo" : "Change Photo",
                          systemImage: "photo.on.rectangle")
                }
                if let previewImage {
                    Image(uiImage: previewImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 280)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            } header: {
                Text("Question Paper")
            } footer: {
                Text("Take a clear photo of the full question paper.")
            }

            Section("Note (optional)") {
                TextField("e.g. Section A only, 2nd CT", text: $note, axis: .vertical)
                    .lineLimit(2...5)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task { await save() }
                } label: {
                    HStack {
                        Spacer()
                        if isSaving {
                            ProgressView()
                        } else {
                            Text(isEditing ? "Save Changes" : "Upload Question").bold()
                        }
                        Spacer()
                    }
                }
                .disabled(isSaving || selectedCourse == nil)
            }
        }
        .navigationTitle(isEditing ? "Edit Question" : "Upload Question")
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear(perform: setup)
        .onChange(of: department) { _, _ in
            if selectedCourse == nil {
                courseCode = coursesForDept.first?.code ?? ""
            }
        }
        .onChange(of: photoItem) { _, newItem in
            Task { await loadPhoto(newItem) }
        }
        .alert("Uploaded!", isPresented: $showSuccess) {
            Button("OK") { onFinish?() }
        } message: {
            Text("Thanks for sharing. Your question is now visible to everyone.")
        }
    }

    // MARK: - Actions

    private func setup() {
        guard !didSetup else { return }
        didSetup = true

        if let q = editing {
            department = q.department
            courseCode = q.courseCode
            year = q.year
            examType = ExamType(rawValue: q.examType) ?? .termFinal
            note = q.note
            if let id = q.id {
                Task { previewImage = await questionVM.fetchImage(for: id) }
            }
        } else {
            department = departments.first?.code ?? ""
            courseCode = departments.first?.courses.first?.code ?? ""
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                imageData = data
                previewImage = UIImage(data: data)
                errorMessage = nil
            }
        } catch {
            errorMessage = "Could not load the selected photo."
        }
    }

    private func save() async {
        guard let uid = auth.uid, let course = selectedCourse else { return }
        if !isEditing && imageData == nil {
            errorMessage = "Please select a photo of the question paper."
            return
        }

        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            var compressed: Data?
            if let imageData {
                compressed = try ImageCompressor.compressForFirestore(imageData)
            }

            if var q = editing {
                q.department = department
                q.courseCode = course.code
                q.courseTitle = course.title
                q.year = year
                q.examType = examType.rawValue
                q.note = trimmedNote
                try await questionVM.update(q, newImageData: compressed)
                dismiss()
            } else {
                guard let compressed else { return }
                let name = auth.displayName.isEmpty ? auth.email : auth.displayName
                try await questionVM.upload(course: course,
                                            department: department,
                                            year: year,
                                            examType: examType,
                                            note: trimmedNote,
                                            imageData: compressed,
                                            uploaderId: uid,
                                            uploaderName: name)
                resetForm()
                showSuccess = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func resetForm() {
        note = ""
        photoItem = nil
        imageData = nil
        previewImage = nil
    }
}
