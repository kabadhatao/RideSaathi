import { DOMParser } from '@xmldom/xmldom';

/**
 * Parse OfflinePaperlessKyc XML with XXE-hardening (no custom entity expansion).
 * @xmldom does not resolve external entities by default when used carefully.
 */
export function parseOfflineKycXml(xmlBuffer) {
  const xml = bufferToSafeString(xmlBuffer);
  if (/<!ENTITY/i.test(xml) || /SYSTEM\s+["']/i.test(xml)) {
    throw Object.assign(new Error('XML contains forbidden entity declarations'), {
      code: 'XXE_REJECTED',
    });
  }

  const doc = new DOMParser({
    onError(level, message) {
      if (level === 'error' || level === 'fatalError') {
        throw Object.assign(new Error(`XML parse error: ${message}`), {
          code: 'XML_PARSE',
        });
      }
    },
  }).parseFromString(xml, 'text/xml');

  const root =
    doc.getElementsByTagName('OfflinePaperlessKyc')[0] ||
    doc.documentElement;

  if (!root || root.nodeName !== 'OfflinePaperlessKyc') {
    throw Object.assign(new Error('Root element must be OfflinePaperlessKyc'), {
      code: 'XML_INVALID',
    });
  }

  const uidaiReferenceId = root.getAttribute('referenceId') || '';
  const version = root.getAttribute('version') || '';

  const poi = firstChild(root, 'Poi') || firstChild(root, 'poi');
  const poa = firstChild(root, 'Poa') || firstChild(root, 'poa');
  const phtNode = firstChild(root, 'Pht') || firstChild(root, 'pht');

  const name = poi?.getAttribute('name') || textOf(poi, 'name') || null;
  const dob =
    poi?.getAttribute('dob') ||
    poi?.getAttribute('yob') ||
    textOf(poi, 'dob') ||
    textOf(poi, 'yob') ||
    null;
  const gender = poi?.getAttribute('gender') || textOf(poi, 'gender') || null;

  const addressSummary = poa ? formatAddress(poa) : null;
  const photographBase64 = (phtNode?.textContent || '').trim() || null;

  return {
    xmlString: xml,
    document: doc,
    root,
    version,
    uidaiReferenceId,
    name,
    dateOfBirth: dob,
    gender,
    addressSummary,
    photographBase64,
    photoMimeHint: photographBase64 ? 'image/jp2' : null,
    aadhaarLast4: uidaiReferenceId.slice(0, 4) || null,
  };
}

function bufferToSafeString(buf) {
  const str = Buffer.isBuffer(buf) ? buf.toString('utf8') : String(buf);
  if (str.length > 2_000_000) {
    throw Object.assign(new Error('XML too large'), { code: 'XML_TOO_LARGE' });
  }
  return str.replace(/^\uFEFF/, '');
}

function firstChild(parent, localName) {
  if (!parent?.childNodes) return null;
  for (let i = 0; i < parent.childNodes.length; i += 1) {
    const n = parent.childNodes[i];
    if (n.nodeType === 1 && (n.nodeName === localName || n.localName === localName)) {
      return n;
    }
  }
  return null;
}

function textOf(parent, localName) {
  const n = firstChild(parent, localName);
  return n?.textContent?.trim() || null;
}

function formatAddress(poa) {
  const parts = [
    poa.getAttribute('careof') || poa.getAttribute('careOf'),
    poa.getAttribute('house'),
    poa.getAttribute('street'),
    poa.getAttribute('loc') || poa.getAttribute('landmark'),
    poa.getAttribute('vtc'),
    poa.getAttribute('subdist'),
    poa.getAttribute('dist'),
    poa.getAttribute('state'),
    poa.getAttribute('pc') || poa.getAttribute('pincode'),
    poa.getAttribute('country'),
  ]
    .map((x) => (x || '').trim())
    .filter(Boolean);
  return parts.join(', ') || null;
}
