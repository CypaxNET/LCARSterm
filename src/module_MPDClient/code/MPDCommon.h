/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Private definitions for MPDNotifier and MPDClient class.
 */
/************************************************************************//*@}*/

#ifndef MPDCOMMON_H
#define MPDCOMMON_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
#define MPD_MAX_REPLY_DELAY (100)
#define MPD_RETURN_OK       "OK"
#define MPD_LIST_DELIMITER  "\n"
#define MPD_TRUE            "1"
#define MPD_FALSE           "0"
#define MPD_COMMAND_END     "\n"
#define MPD_UNKNOWN_TAG     "UNKNOWN"

/***** End of: define Constants *****************************************//*@}*/


/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
//! List of supported request commands
/*! Requests can be complemented by parameters. @sa bufferRequest */
    typedef enum _MPD_RequestEnum{
        E_MPD_IDLE,         /**< idle mode enabled */
        E_MPD_NOIDLE,       /**< idle mode disabled */
        E_MPD_STATUS,       /**< request status information */
        E_MPD_PLAY,         /**< request playing */
        E_MPD_STOP,         /**< request stop */
        E_MPD_NEXT,         /**< request playing next song */
        E_MPD_PREV,         /**< request playing previous song */
        E_MPD_PAUSE,        /**< request pausing */
        E_MPD_SEEK,         /**< request seeking */
        E_MPD_RANDOM,       /**< request setting random mode */
        E_MPD_REPEAT,       /**< request setting repeat mode */
        E_MPD_CROSSFADE,    /**< request setting crossfade value */
        E_MPD_VOLUME,       /**< request setting volume */
        E_MPD_SHUFFLE,      /**< request shuffling queue */
        E_MPD_PLAYSONG,     /**< request playing specific song in queue */
        E_MPD_REMOVESONG,   /**< request removing song from queue */
        E_MPD_LOADPLAYLIST, /**< request adding playlist to queue */
        E_MPD_CLEARQUEUE,   /**< request clearing queue */
        E_MPD_ADDTOQUEUE,   /**< request adding song to queue */
        E_MPD_UPDATEQUEUE,  /**< request listing queue */
        E_MPD_LISTARTIST,   /**< request listing artists */
        E_MPD_LISTALBUM,    /**< request listing albums */
        E_MPD_LISTTITLE,    /**< request listing titles */
        E_MPD_LISTGENRE,    /**< request listing genres */
        E_MPD_LISTPLAYLISTS, /**< request listing playlitsts */
        E_MPD_LISTPLAYLISTITEMS, /**< request listing playlitst items */
        E_MPD_UPDATEDB,     /**< request updating the music database */
        E_MPD_ADDURI,       /**< request adding a song or stream (URI) to the queue */
        E_MPD_CURRENTSONG   /**< request the tags of the current song (e.g. title of a stream) */
    } MPD_RequestEnum;

    // Type of request list entries
    typedef struct _MPD_Request{
        MPD_RequestEnum eRequest;
        QString requestString;
    } MPD_Request;
/***** End of: typedef Types ********************************************//*@}*/


/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/***** End of: Classes **************************************************//*@}*/

#endif // MPDCOMMON_H
/**** Last line of source code                                             ****/
