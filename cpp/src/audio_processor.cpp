#include "audio_processor.h"

using namespace godot;

void AudioProcessor::_bind_methods() {
    ClassDB::bind_method(D_METHOD("test_connection"), &AudioProcessor::test_connection);
}

AudioProcessor::AudioProcessor() {
    // Khởi tạo các biến nếu có
}

AudioProcessor::~AudioProcessor() {
    // Giải phóng tài nguyên
}

String AudioProcessor::test_connection() {
    return String("Hello VietStage from GDExtension (C++)!");
}
