import { Router } from 'express';
import { z } from 'zod';
import { uploadOfflineZip } from '../middleware/upload.js';
import { requireApiKey } from '../middleware/auth.js';
import {
  processOfflineXmlUpload,
  getKycStatus,
  getKycDetails,
} from '../services/kycService.js';
import { safeUnlink } from '../utils/cleanup.js';

const router = Router();

const uploadSchema = z.object({
  shareCode: z
    .string()
    .trim()
    .regex(/^[A-Za-z0-9]{4}$/, 'Share Code must be exactly 4 alphanumeric characters'),
  consent: z.union([z.literal('true'), z.literal(true), z.literal('on')]),
});

router.post('/offline-xml/upload', requireApiKey, (req, res) => {
  uploadOfflineZip(req, res, async (err) => {
    if (err) {
      return res.status(400).json({
        error: 'Upload failed',
        message: err.message || 'Invalid upload',
      });
    }

    const zipPath = req.file?.path;
    if (!zipPath) {
      return res.status(400).json({
        error: 'Validation failed',
        message: 'zipFile is required',
      });
    }

    try {
      const parsed = uploadSchema.safeParse({
        shareCode: req.body?.shareCode,
        consent: req.body?.consent,
      });
      if (!parsed.success) {
        await safeUnlink(zipPath);
        return res.status(400).json({
          error: 'Validation failed',
          message: parsed.error.errors.map((e) => e.message).join('; '),
        });
      }

      const record = await processOfflineXmlUpload({
        zipPath,
        shareCode: parsed.data.shareCode,
        consent: true,
      });

      const statusCode = record.verificationStatus === 'VERIFIED' ? 200 : 422;
      return res.status(statusCode).json({
        referenceId: record.referenceId,
        verificationStatus: record.verificationStatus,
        failureReason: record.failureReason,
        verificationTimestamp: record.verificationTimestamp,
      });
    } catch (e) {
      await safeUnlink(zipPath);
      return res.status(500).json({
        error: 'Processing error',
        message: 'Unable to process Offline e-KYC upload',
      });
    }
  });
});

router.get('/status/:referenceId', requireApiKey, async (req, res) => {
  try {
    const data = await getKycStatus(req.params.referenceId);
    return res.json(data);
  } catch (err) {
    return res.status(err.status || 500).json({
      error: err.code || 'ERROR',
      message: err.message,
    });
  }
});

router.get('/details/:referenceId', requireApiKey, async (req, res) => {
  try {
    const data = await getKycDetails(req.params.referenceId);
    return res.json(data);
  } catch (err) {
    return res.status(err.status || 500).json({
      error: err.code || 'ERROR',
      message: err.message,
    });
  }
});

export default router;
