/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Project defines.
 */
/************************************************************************//*@}*/

#ifndef VERSION_H
#define VERSION_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/

/*
 * Version a.b.c.d, update manually:
 *  a: major version, only for a new development (3 = Qt6 version)
 *  b: new big feature (e.g. weather report, bus timetable)
 *  c: design change or new small feature
 *  d: bug fix, typo, etc.
 * When a number is increased, all numbers behind it are reset to 0.
 */
#define VER_MAJOR                   3
#define VER_FEATURE                 1
#define VER_MINOR                   0
#define VER_FIX                     1

#define VER_STRINGIFY2(x)           #x
#define VER_STRINGIFY(x)            VER_STRINGIFY2(x)
#define VER_STRING                  VER_STRINGIFY(VER_MAJOR) "." VER_STRINGIFY(VER_FEATURE) "." VER_STRINGIFY(VER_MINOR) "." VER_STRINGIFY(VER_FIX)

#define VER_FILEVERSION             VER_MAJOR,VER_FEATURE,VER_MINOR,VER_FIX
#define VER_FILEVERSION_STR         VER_STRING

#define VER_PRODUCTVERSION          VER_MAJOR,VER_FEATURE,VER_MINOR,VER_FIX
#define VER_PRODUCTVERSION_STR      VER_STRING

#define VER_COMPANYNAME_STR         "cypax.net"
#define VER_FILEDESCRIPTION_STR     "LCARS terminal"
#define VER_INTERNALNAME_STR        "LCARS terminal " VER_STRING
#define VER_LEGALCOPYRIGHT_STR      "Copyright (C) 2014-2026 Cypax, GPL v3 or later"
#define VER_LEGALTRADEMARKS1_STR    ""
#define VER_LEGALTRADEMARKS2_STR    ""
#define VER_ORIGINALFILENAME_STR    "LCARS terminal"
#define VER_PRODUCTNAME_STR         "LCARS terminal"

#define VER_COMPANYDOMAIN_STR       "cypax.net"

/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/***** End of: Classes **************************************************//*@}*/

#endif // VERSION_H
/**** Last line of source code                                             ****/
