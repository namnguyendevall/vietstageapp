#ifndef AUDIO_PROCESSOR_H
#define AUDIO_PROCESSOR_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace godot {

class AudioProcessor : public Node {
    GDCLASS(AudioProcessor, Node);

protected:
    static void _bind_methods();

public:
    AudioProcessor();
    ~AudioProcessor();

    String test_connection();
};

} // namespace godot

#endif // AUDIO_PROCESSOR_H
