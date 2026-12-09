#include "MPDStatus.h"

MPDStatus::MPDStatus(QObject *parent) : QObject(parent)
{

}

MPDStatus::MPDStatus(const MPDStatus &other) : QObject((QObject*)&other)
{
  *this = other;
}

// MPDStatus operator =
MPDStatus& MPDStatus::operator = (const MPDStatus &other)
{
    connected = other.connected;
    playState = other.playState;
    crossfade = other.crossfade;
    volume = other.volume;
    random = other.random;
    repeat = other.repeat;
    updatingJobID = other.updatingJobID;
    return *this;
}


/*
MPDStatus::MPDStatus(MPDStatus& obj) : QObject(obj)
{
    // copy the values
    connected = obj.connected;
    playState = obj.playState;
    crossfade = obj.crossfade;
    volume = obj.volume;
    random = obj.random;
    repeat = obj.repeat;
}
*/

/*
bool MPDStatus::operator== (const MPDStatus& obj1, const MPDStatus& obj2)
{
    return (obj1.connected == obj2.connected &&
            obj1.playState == obj2.playState &&
            obj1.crossfade == obj2.crossfade &&
            obj1.volume == obj2.volume &&
            obj1.random == obj2.random &&
            obj1.repeat == obj2.repeat);
}

bool MPDStatus::operator!= (const MPDStatus& obj1, const MPDStatus& obj2)
{
    return !(obj1 == obj2);
}
*/
