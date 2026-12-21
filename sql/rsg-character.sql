-- Only needed if you import tables yourself. The resource creates these tables itself on start.
-- Keep in step with MySQL.ready in server/appearance.lua. Requires rsg-core's rsg_characters table.
CREATE TABLE IF NOT EXISTS rsg_outfits (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    citizenid VARCHAR(12) NOT NULL,
    name VARCHAR(40) NOT NULL,
    code VARCHAR(10) NULL,
    data TEXT NOT NULL,
    UNIQUE KEY code (code),
    KEY citizenid (citizenid)
);

CREATE TABLE IF NOT EXISTS rsg_face_presets (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    citizenid VARCHAR(12) NOT NULL,
    name VARCHAR(40) NOT NULL,
    code VARCHAR(10) NULL,
    data TEXT NOT NULL,
    UNIQUE KEY code (code),
    KEY citizenid (citizenid)
);
